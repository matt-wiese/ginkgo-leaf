variable "bucket_name" {
  description = "Name of the Terraform state bucket."
  type        = string
}

variable "noncurrent_version_days" {
  description = "Days to keep old state versions."
  type        = number
  default     = 90
}
