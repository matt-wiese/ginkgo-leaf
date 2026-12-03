variable "region" {
  description = "AWS Region for the state bucket."
  type        = string
  default     = "us-west-2"
}

variable "management_account_id" {
  description = "12-digit ID of the management account."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.management_account_id))
    error_message = "management_account_id must be a 12-digit AWS account ID."
  }
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name. If it's taken, change it here and in every backend block."
  type        = string
  default     = "ginkgo-leaf-terraform-state"
}
