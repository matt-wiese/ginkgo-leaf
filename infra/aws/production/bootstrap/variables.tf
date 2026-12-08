variable "region" {
  description = "AWS Region for the state bucket."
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
