# Staging's API infrastructure: where its images live, the role that GitHub Actions
# uses to push them (ADR 0015), and the service that runs them (ADR 0017).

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

data "aws_iam_policy_document" "image_push_trust" {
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
  assume_role_policy   = data.aws_iam_policy_document.image_push_trust.json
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
