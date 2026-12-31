# Staging's API infrastructure: where its images live (ADR 0015), the service that runs
# them (ADR 0017), and the roles GitHub Actions uses to push and deploy them (ADR 0019).

module "repository" {
  source = "../../../modules/container-repository"

  name = "ginkgo-leaf-api"
}

# Registry-wide, so there's exactly one per account and Region: scan every image when
# it's pushed. Basic scanning is free; enhanced scanning (Amazon Inspector) is charged.
resource "aws_ecr_registry_scanning_configuration" "this" {
  scan_type = "BASIC"

  rule {
    scan_frequency = "SCAN_ON_PUSH"

    repository_filter {
      filter      = "*"
      filter_type = "WILDCARD"
    }
  }
}

# The account's GitHub OIDC provider is managed by infra/aws/staging/site.
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

# Who may assume the two GitHub Actions roles below: jobs in the staging environment.
data "aws_iam_policy_document" "github_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Exactly one repository (by ID) and one environment. No wildcards.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_subject_prefix}:environment:staging"]
    }
  }
}

data "aws_iam_policy_document" "image_push" {
  statement {
    sid       = "SignInToTheRegistry"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # This action can't be limited to one repository.
  }

  statement {
    sid = "PushAndCheckImages"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:DescribeImages",
    ]
    resources = [module.repository.arn]
  }
}

resource "aws_iam_role" "image_push" {
  name                 = "ginkgo-leaf-staging-api-image-push"
  description          = "Assumed by GitHub Actions jobs in the staging environment to push API images."
  assume_role_policy   = data.aws_iam_policy_document.github_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "image_push" {
  name   = "push-api-images"
  role   = aws_iam_role.image_push.id
  policy = data.aws_iam_policy_document.image_push.json
}

# ---- The service (ADR 0017) ----

# Staging's network, from infra/aws/staging/network, found by its tags.
data "aws_vpc" "staging" {
  tags = {
    Name = "ginkgo-leaf-staging"
  }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.staging.id]
  }

  tags = {
    Tier = "private"
  }
}

# ECS's own role in this account. AWS creates it on first use, but the first service
# can then fail while the new role is still spreading through IAM, as Auto Scaling's
# did. Creating it first, here, avoids that.
resource "aws_iam_service_linked_role" "ecs" {
  aws_service_name = "ecs.amazonaws.com"
}

module "service" {
  source = "../../../modules/api-service"

  name              = "ginkgo-leaf-staging-api"
  vpc_id            = data.aws_vpc.staging.id
  subnet_ids        = data.aws_subnets.private.ids
  image             = "${module.repository.url}:${var.image_tag}"
  repository_arn    = module.repository.arn
  capacity_provider = "FARGATE_SPOT"

  depends_on = [aws_iam_service_linked_role.ecs]
}

# ---- Deploying a new image (ADR 0019) ----

# Separate from the push role: pushing an image doesn't let a job run it.
data "aws_iam_policy_document" "deploy" {
  statement {
    sid       = "ReadTaskDefinitions"
    actions   = ["ecs:DescribeTaskDefinition"]
    resources = ["*"] # This action can't be limited to one task definition.
  }

  statement {
    sid       = "RegisterRevisions"
    actions   = ["ecs:RegisterTaskDefinition"]
    resources = ["${module.service.task_definition_arn_without_revision}:*"]
  }

  statement {
    sid       = "UpdateTheService"
    actions   = ["ecs:DescribeServices", "ecs:UpdateService"]
    resources = [module.service.service_arn]
  }

  # A task definition names the two roles its tasks use. Registering one means handing
  # those roles to ECS, which needs permission: these two roles, to ECS tasks only.
  statement {
    sid       = "PassTheTaskRoles"
    actions   = ["iam:PassRole"]
    resources = [module.service.execution_role_arn, module.service.task_role_arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "deploy" {
  name                 = "ginkgo-leaf-staging-api-deploy"
  description          = "Assumed by GitHub Actions jobs in the staging environment to deploy the API."
  assume_role_policy   = data.aws_iam_policy_document.github_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "deploy" {
  name   = "deploy-api"
  role   = aws_iam_role.deploy.id
  policy = data.aws_iam_policy_document.deploy.json
}

# ---- CloudFront's way in (ADR 0018) ----

# CloudFront created this group, and manages it, when infra/aws/staging/site made the
# VPC origin. That root has to be applied before this rule can exist.
data "aws_security_group" "cloudfront_vpc_origins" {
  name   = "CloudFront-VPCOrigins-Service-SG"
  vpc_id = data.aws_vpc.staging.id
}

# The load balancer's only inbound rule. Only this account's CloudFront distributions
# connect from that group.
resource "aws_vpc_security_group_ingress_rule" "load_balancer_from_cloudfront" {
  security_group_id            = module.service.load_balancer_security_group_id
  description                  = "HTTP from the CloudFront VPC origin"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = data.aws_security_group.cloudfront_vpc_origins.id
}
