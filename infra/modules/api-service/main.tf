# The API on ECS Fargate (ADR 0017): a cluster, the task definition (what to run), the
# service (keeps it running), the two roles a task uses, its logs and its security
# group. In front of it, an internal load balancer (ADR 0018).

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  container_name = "api"
}

resource "aws_ecs_cluster" "this" {
  name = var.name

  # Extra CloudWatch metrics, charged per metric. Decided with monitoring in March.
  setting {
    name  = "containerInsights"
    value = "disabled"
  }
}

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name       = aws_ecs_cluster.this.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${var.name}"
  retention_in_days = var.log_retention_days
}

# ---- Roles ----
# The execution role is ECS's: it pulls the image and writes the logs before and
# while the app runs. The task role is the app's own, for any AWS API it calls.

data "aws_iam_policy_document" "execution_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "execution" {
  name               = "${var.name}-execution"
  description        = "Used by ECS to pull the API image and write its logs."
  assume_role_policy = data.aws_iam_policy_document.execution_trust.json
}

# The same permissions as AWS's AmazonECSTaskExecutionRolePolicy, limited to this
# repository and this log group.
data "aws_iam_policy_document" "execution" {
  statement {
    sid       = "SignInToTheRegistry"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # This action can't be limited to one repository.
  }

  statement {
    sid = "PullTheImage"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
    ]
    resources = [var.repository_arn]
  }

  statement {
    sid       = "WriteLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.this.arn}:*"]
  }
}

resource "aws_iam_role_policy" "execution" {
  name   = "pull-image-and-write-logs"
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.execution.json
}

# ECS may assume the task role only for tasks in this account and Region, so no other
# account can get ECS to act with it (the "confused deputy" problem).
data "aws_iam_policy_document" "task_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:ecs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

# No permissions yet: the API doesn't call any AWS service. Later sessions add them here.
resource "aws_iam_role" "task" {
  name               = "${var.name}-task"
  description        = "The API's own permissions, for AWS calls made by its code."
  assume_role_policy = data.aws_iam_policy_document.task_trust.json
}

# ---- Network ----

# Changing a security group's description replaces the group, which can't happen while
# tasks use it. This one is out of date (the load balancer can now connect in) but stays.
resource "aws_security_group" "this" {
  name        = "${var.name}-tasks"
  description = "API tasks: no inbound yet, HTTPS out"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-tasks"
  }
}

# The only way in: the API's port, from the load balancer.
resource "aws_vpc_security_group_ingress_rule" "tasks_from_load_balancer" {
  security_group_id            = aws_security_group.this.id
  description                  = "API port from the load balancer"
  ip_protocol                  = "tcp"
  from_port                    = var.container_port
  to_port                      = var.container_port
  referenced_security_group_id = aws_security_group.load_balancer.id
}

# Out through the NAT instance (ECR, CloudWatch Logs, later Stripe) or the S3 gateway
# endpoint (image layers).
resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.this.id
  description       = "HTTPS to AWS services and the internet"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# ---- Load balancer ----
# Internal: it has only private addresses, in the private subnets. CloudFront reaches
# it through a VPC origin, so nothing else on the internet can (ADR 0018).

resource "aws_security_group" "load_balancer" {
  name        = "${var.name}-load-balancer"
  description = "API load balancer: HTTP in from CloudFront, out to the API tasks"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-load-balancer"
  }
}

# The rule that lets CloudFront in belongs to the root module, because CloudFront creates
# the security group it points at. Without that rule, nothing can connect.

resource "aws_vpc_security_group_egress_rule" "load_balancer_to_tasks" {
  security_group_id            = aws_security_group.load_balancer.id
  description                  = "API port on the API tasks"
  ip_protocol                  = "tcp"
  from_port                    = var.container_port
  to_port                      = var.container_port
  referenced_security_group_id = aws_security_group.this.id
}

resource "aws_lb" "this" {
  name               = var.name
  load_balancer_type = "application"
  internal           = true
  subnets            = var.subnet_ids
  security_groups    = [aws_security_group.load_balancer.id]

  # Reject requests with malformed headers instead of passing them on (Security Hub
  # control ELB.4).
  drop_invalid_header_fields = true
}

resource "aws_lb_target_group" "this" {
  name        = var.name
  vpc_id      = var.vpc_id
  target_type = "ip" # Fargate tasks register by their IP address.
  protocol    = "HTTP"
  port        = var.container_port

  # After a task stops getting new requests, how long to wait for its open ones to
  # finish. The default, 300 seconds, would add five minutes to every deployment.
  deregistration_delay = 30

  health_check {
    path                = "/api/health"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# Plain HTTP: the traffic stays inside AWS, between CloudFront's network interface in
# the VPC and the load balancer (ADR 0018).
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}

# ---- What runs, and how ----

# Terraform owns every setting here except which image runs. A deployment copies the
# newest revision, changes the image and registers the copy as the next one (ADR 0019).
# So a change made here reaches the running service with the next deployment.
resource "aws_ecs_task_definition" "this" {
  family                   = var.name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  # Graviton. The image is built for arm64 (ADR 0015).
  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "ARM64"
  }

  container_definitions = jsonencode([
    {
      name      = local.container_name
      image     = var.image
      essential = true

      # AWS stores these as empty lists. Writing them here stops every plan from
      # replacing the task definition.
      environment    = []
      mountPoints    = []
      volumesFrom    = []
      systemControls = []

      portMappings = [
        { containerPort = var.container_port, hostPort = var.container_port, protocol = "tcp" },
      ]

      # The same lockdown as the smoke test: nothing can write to the image's files,
      # and the process has no Linux capabilities. The image already runs as `node`.
      readonlyRootFilesystem = true
      linuxParameters = {
        capabilities = { add = [], drop = ["ALL"] }
      }

      # ECS ignores the image's HEALTHCHECK, so the check is repeated here.
      healthCheck = {
        command     = ["CMD", "node", "-e", "fetch('http://127.0.0.1:${var.container_port}/api/health').then(r => process.exit(r.ok ? 0 : 1), () => process.exit(1))"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 10
      }

      # Non-blocking: if CloudWatch is slow, log lines wait in a buffer instead of
      # stalling the app.
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.this.name
          awslogs-region        = data.aws_region.current.region
          awslogs-stream-prefix = local.container_name
          mode                  = "non-blocking"
          max-buffer-size       = "4m"
        }
      }
    },
  ])
}

resource "aws_ecs_service" "this" {
  name            = var.name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count

  capacity_provider_strategy {
    capacity_provider = var.capacity_provider
    weight            = 1
  }

  # Private subnets, no public IP: reachable only from inside the VPC.
  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.this.id]
    assign_public_ip = false
  }

  # Each task joins the target group, and gets traffic once its health check passes.
  load_balancer {
    target_group_arn = aws_lb_target_group.this.arn
    container_name   = local.container_name
    container_port   = var.container_port
  }

  # Ignore failed load balancer health checks for a new task's first 30 seconds.
  health_check_grace_period_seconds = 30

  # Rolling deployments: start the new task, wait until it's healthy, then stop the
  # old one. If new tasks keep failing, roll back to the last working revision.
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Apply waits until the deployment has finished, so a broken task fails the apply.
  wait_for_steady_state = true

  propagate_tags          = "SERVICE"
  enable_ecs_managed_tags = true

  # Deployments choose the revision. Without this, every apply would undo the last one.
  lifecycle {
    ignore_changes = [task_definition]
  }

  # A target group can't take tasks until a listener connects it to the load balancer.
  depends_on = [aws_ecs_cluster_capacity_providers.this, aws_lb_listener.http]
}
