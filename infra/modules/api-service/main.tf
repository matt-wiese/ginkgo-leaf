# The API on ECS Fargate (ADR 0017): a cluster, the task definition (what to run), the
# service (keeps it running), the two roles a task uses, its logs and its security
# group.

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

resource "aws_security_group" "this" {
  name        = "${var.name}-tasks"
  description = "API tasks: no inbound yet, HTTPS out"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-tasks"
  }
}

# Nothing can connect in yet. The load balancer's security group gets the only inbound
# rule, in the session that adds it.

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

# ---- What runs, and how ----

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

  depends_on = [aws_ecs_cluster_capacity_providers.this]
}
