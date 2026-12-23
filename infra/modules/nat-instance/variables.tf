variable "name" {
  description = "Name of the instance and everything that goes with it, such as ginkgo-leaf-staging-nat."
  type        = string
}

variable "vpc_id" {
  description = "VPC to run in."
  type        = string
}

variable "subnet_id" {
  description = "Public subnet to run in. The instance always runs in this subnet's zone."
  type        = string
}

variable "route_table_id" {
  description = "Route table whose default route (0.0.0.0/0) goes through the instance: the private tier's."
  type        = string
}

variable "client_cidr_blocks" {
  description = "Ranges that may send traffic through the instance: the private subnets."
  type        = list(string)

  validation {
    condition     = length(var.client_cidr_blocks) > 0 && alltrue([for block in var.client_cidr_blocks : can(cidrnetmask(block))])
    error_message = "client_cidr_blocks must be a non-empty list of IPv4 ranges, such as 10.20.10.0/24."
  }
}

variable "instance_type" {
  description = "An arm64 (Graviton) instance type, to match the AMI."
  type        = string
  default     = "t4g.micro"

  validation {
    condition     = can(regex("^[a-z]+[0-9]+g[a-z]*\\.", var.instance_type))
    error_message = "instance_type must be a Graviton type, such as t4g.micro."
  }
}
