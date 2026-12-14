locals {
  default_tags = {
    Project     = "ginkgo-leaf"
    Environment = "production"
    ManagedBy   = "terraform"
    Repository  = "matt-wiese/ginkgo-leaf"
    Module      = "infra/aws/production/site"
  }
}

# Credentials from single sign-on session (AWS_PROFILE=gl-production).
provider "aws" {
  region              = var.region
  allowed_account_ids = [var.account_id]

  default_tags {
    tags = local.default_tags
  }
}

# CloudFront only uses ACM certificates from us-east-1.
provider "aws" {
  alias               = "us_east_1"
  region              = "us-east-1"
  allowed_account_ids = [var.account_id]

  default_tags {
    tags = local.default_tags
  }
}

# The ginkgo-leaf.com zone is in the management account, can only be written to
# through the scoped role from infra/aws/dns, which allows production's names alone.
provider "aws" {
  alias  = "dns"
  region = var.region

  assume_role {
    role_arn     = var.dns_role_arn
    session_name = "terraform-production-site"
  }
}
