variable "name" {
  description = "Name of the database instance and everything that goes with it, such as ginkgo-leaf-staging."
  type        = string
}

variable "vpc_id" {
  description = "VPC to run in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets for the database: the isolated tier, in at least two zones."
  type        = list(string)
}

variable "client_security_group_id" {
  description = "The only security group that may connect: the API tasks. It also gets the outbound rule it needs."
  type        = string
}

variable "database_name" {
  description = "Name of the first database, created with the instance."
  type        = string
}

variable "major_version" {
  description = "PostgreSQL major version. Raising it is an upgrade to plan, not a routine change."
  type        = string
  default     = "18"

  validation {
    condition     = can(regex("^[0-9]{2}$", var.major_version))
    error_message = "major_version must be a major version only, such as 18."
  }
}

variable "instance_class" {
  description = "Instance size. db.t4g.micro is the smallest: 2 burstable vCPUs and 1 GiB."
  type        = string
  default     = "db.t4g.micro"
}

variable "multi_az" {
  description = "Keep a standby copy in a second zone. Doubles the cost."
  type        = bool
  default     = false
}

variable "max_storage_gib" {
  description = "Storage grows by itself up to this size when it runs low. It can't shrink again."
  type        = number
  default     = 50
}

variable "backup_retention_days" {
  description = "How many days back the database can be restored to."
  type        = number
  default     = 7
}

variable "apply_immediately" {
  description = "Make changes at once instead of in the maintenance window. Some restart the database."
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "How long CloudWatch keeps the database's logs."
  type        = number
  default     = 30
}
