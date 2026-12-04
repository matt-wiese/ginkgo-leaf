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
