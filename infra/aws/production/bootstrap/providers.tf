# Credentials from single sign-on session (AWS_PROFILE=gl-production).
provider "aws" {
  region = var.region

  # Refuse to run against any other account.
  allowed_account_ids = [var.account_id]

  default_tags {
    tags = {
      Project     = "ginkgo-leaf"
      Environment = "production"
      ManagedBy   = "terraform"
      Repository  = "matt-wiese/ginkgo-leaf"
      Module      = "infra/aws/production/bootstrap"
    }
  }
}
