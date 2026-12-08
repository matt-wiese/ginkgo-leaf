terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0" # lower bound only; root modules pin the exact range. Match your root's major version.
    }
  }
}
