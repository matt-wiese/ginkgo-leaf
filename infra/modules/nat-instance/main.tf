# A NAT instance (ADR 0016): outbound internet for private subnets, through one small
# EC2 instance in a public subnet.
#
# Everything that must outlive an instance belongs to its network interface: the
# private IP that the private route points at, the public IP, the security group, and
# source/destination check switched off. The Auto Scaling group keeps one instance
# running with that interface, so replacing the instance changes nothing else.

data "aws_subnet" "this" {
  id = var.subnet_id
}

# Provider default tags don't reach instances that an Auto Scaling group launches, so
# the launch template copies them.
data "aws_default_tags" "current" {}

resource "aws_security_group" "this" {
  name        = var.name
  description = "NAT instance: HTTPS in from private subnets, HTTPS out to the internet"
  vpc_id      = var.vpc_id

  tags = {
    Name = var.name
  }
}

resource "aws_vpc_security_group_ingress_rule" "https_from_clients" {
  for_each = toset(var.client_cidr_blocks)

  security_group_id = aws_security_group.this.id
  description       = "HTTPS from a private subnet"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = each.value
}

# HTTPS is the only way out, for forwarded traffic and for the instance's own (package
# installs, Session Manager). Another port means another rule here.
resource "aws_vpc_security_group_egress_rule" "https_to_internet" {
  security_group_id = aws_security_group.this.id
  description       = "HTTPS to the internet"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_network_interface" "this" {
  subnet_id       = var.subnet_id
  security_groups = [aws_security_group.this.id]
  description     = "${var.name}: target of the default route of the private subnets"

  # Accept and send packets that aren't addressed to or from this interface, which is
  # what forwarding them means.
  source_dest_check = false

  tags = {
    Name = var.name
  }
}

# The public IP stays with the interface, so outbound traffic always comes from it.
resource "aws_eip" "this" {
  domain            = "vpc"
  network_interface = aws_network_interface.this.id

  tags = {
    Name = var.name
  }
}

resource "aws_route" "default" {
  route_table_id         = var.route_table_id
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id   = aws_network_interface.this.id
}

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = var.name
  assume_role_policy = data.aws_iam_policy_document.assume.json
}

# Only what Session Manager needs, for a shell with no SSH keys and no open port.
data "aws_iam_policy_document" "session_manager" {
  statement {
    actions = [
      "ssm:UpdateInstanceInformation",
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "session_manager" {
  name   = "session-manager"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.session_manager.json
}

resource "aws_iam_instance_profile" "this" {
  name = var.name
  role = aws_iam_role.this.name
}

resource "aws_launch_template" "this" {
  name        = var.name
  description = "NAT instance (ADR 0016)"

  # Resolved to the newest Amazon Linux 2023 AMI each time an instance launches, so a
  # new instance is a patched instance.
  image_id      = "resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
  instance_type = var.instance_type

  # The instance's one and only network interface.
  network_interfaces {
    device_index          = 0
    network_interface_id  = aws_network_interface.this.id
    delete_on_termination = false
  }

  iam_instance_profile {
    arn = aws_iam_instance_profile.this.arn
  }

  # Instance metadata only with a session token (IMDSv2).
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  # When CPU credits run out, slow down rather than pay for more.
  credit_specification {
    cpu_credits = "standard"
  }

  user_data = base64encode(templatefile("${path.module}/user-data.sh.tftpl", {
    client_cidr_blocks = join(", ", var.client_cidr_blocks)
  }))

  tag_specifications {
    resource_type = "instance"
    tags          = merge(data.aws_default_tags.current.tags, { Name = var.name })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(data.aws_default_tags.current.tags, { Name = var.name })
  }

  tags = {
    Name = var.name
  }
}

resource "aws_autoscaling_group" "this" {
  name = var.name

  # Exactly one instance, in its network interface's zone (an interface can't move
  # between zones).
  min_size           = 1
  max_size           = 1
  desired_capacity   = 1
  availability_zones = [data.aws_subnet.this.availability_zone]

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  # An interface can be attached to only one instance at a time, so a replacement
  # terminates the old instance before launching the new one. Outbound traffic stops
  # for those few minutes.
  instance_maintenance_policy {
    min_healthy_percentage = 0
    max_healthy_percentage = 100
  }

  # Replace the instance after 30 days at the latest, which patches it (see image_id).
  max_instance_lifetime = 30 * 24 * 60 * 60

  # A change to the launch template replaces the instance during apply.
  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 0
      max_healthy_percentage = 100
    }
  }
}
