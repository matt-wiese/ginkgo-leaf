variable "name" {
  description = "IAM role name."
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN of the account's GitHub OIDC provider."
  type        = string
}

variable "github_subject_prefix" {
  description = "Immutable subject prefix for the repository: repo:OWNER@OWNER-ID/REPO@REPO-ID."
  type        = string

  validation {
    condition     = can(regex("^repo:[^/@]+@[0-9]+/[^/@]+@[0-9]+$", var.github_subject_prefix))
    error_message = "Use the immutable format with numeric IDs, e.g. repo:octo-org@123456/octo-repo@456789."
  }
}

variable "github_environment" {
  description = "GitHub environment whose jobs may assume this role."
  type        = string
}

variable "bucket_arn" {
  description = "Content bucket the role may sync."
  type        = string
}

variable "distribution_arn" {
  description = "CloudFront distribution the role may invalidate."
  type        = string
}
