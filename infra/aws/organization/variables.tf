variable "region" {
  description = "AWS Region for the provider. Route 53 itself is global."
  type        = string
  default     = "us-west-2"
}

variable "management_account_id" {
  description = "12-digit ID of the management account, where the domain and zone live."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.management_account_id))
    error_message = "management_account_id must be a 12-digit AWS account ID."
  }
}

variable "organization_id" {
  description = "ID of the organization created when IAM Identity Center was enabled."
  type        = string

  validation {
    condition     = can(regex("^o-[a-z0-9]{10,32}$", var.organization_id))
    error_message = "organization_id looks like o-a1b2c3d4e5."
  }
}

variable "owner_email" {
  description = "Base address for the new accounts' emails (user+aws-staging@example.com). Set in owner.private.auto.tfvars, which is git-ignored."
  type        = string

  validation {
    condition     = can(regex("^[^@+[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", var.owner_email))
    error_message = "owner_email must be a plain address like user@example.com, without a +tag."
  }
}

variable "sso_username" {
  description = "Your IAM Identity Center user name (set in owner.private.auto.tfvars)."
  type        = string
}

variable "monthly_budget_usd" {
  description = "Monthly AWS spend (whole organization) that triggers budget alerts."
  type        = number
  default     = 75

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "monthly_budget_usd must be greater than 0."
  }
}
