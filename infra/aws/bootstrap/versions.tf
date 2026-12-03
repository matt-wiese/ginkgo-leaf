terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Commented out until the bucket exists.
  # backend "s3" {
  #   bucket       = "ginkgo-leaf-terraform-state"
  #   key          = "aws/bootstrap/terraform.tfstate"
  #   region       = "us-west-2"
  #   use_lockfile = true
  # }
}
