variable "region" {
  description = "AWS Region for production resources."
  type        = string
  default     = "us-west-2"
}

variable "account_id" {
  description = "12-digit ID of the production account."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "account_id must be a 12-digit AWS account ID."
  }
}

variable "dns_role_arn" {
  description = "Role in the management account that may change production's DNS records (infra/aws/dns output dns_writer_role_arns)."
  type        = string
}

variable "dns_zone_id" {
  description = "ID of the ginkgo-leaf.com hosted zone (infra/aws/dns output zone_id)."
  type        = string
}

variable "github_subject_prefix" {
  description = "Immutable OIDC subject prefix for the repository (same value as staging)."
  type        = string
}
