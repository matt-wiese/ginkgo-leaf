variable "region" {
  description = "AWS Region for staging resources."
  type        = string
  default     = "us-west-2"
}

variable "account_id" {
  description = "12-digit ID of the staging account."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "account_id must be a 12-digit AWS account ID."
  }
}

variable "github_subject_prefix" {
  description = "Immutable OIDC subject prefix for the repository (same value as the site root)."
  type        = string
}
