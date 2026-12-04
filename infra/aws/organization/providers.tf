# Credentials from single sign-on session (AWS_PROFILE=gl-management).
provider "aws" {
  region = var.region

  # Refuse to run against any other account.
  allowed_account_ids = [var.management_account_id]

  # Added to everything this module creates.
  default_tags {
    tags = {
      Project    = "ginkgo-leaf"
      ManagedBy  = "terraform"
      Repository = "matt-wiese/ginkgo-leaf"
      Module     = "infra/aws/organization"
    }
  }
}
