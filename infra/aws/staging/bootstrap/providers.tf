# Credentials from single sign-on session (AWS_PROFILE=gl-staging).
provider "aws" {
  region = var.region

  # Refuse to run against any other account.
  allowed_account_ids = [var.account_id]

  default_tags {
    tags = {
      Project     = "ginkgo-leaf"
      Environment = "staging"
      ManagedBy   = "terraform"
      Repository  = "matt-wiese/ginkgo-leaf"
      Module      = "infra/aws/staging/bootstrap"
    }
  }
}
