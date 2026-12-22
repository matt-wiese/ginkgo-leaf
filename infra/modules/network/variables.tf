variable "name" {
  description = "Name of the VPC, and the prefix for everything in it, such as ginkgo-leaf-staging."
  type        = string
}

variable "cidr_block" {
  description = "The VPC's IPv4 range, such as 10.20.0.0/16."
  type        = string

  # A /16 keeps the subnet layout in main.tf readable. try() turns an invalid range
  # into false instead of an error.
  validation {
    condition     = try(cidrsubnet(var.cidr_block, 0, 0) == var.cidr_block && endswith(var.cidr_block, "/16"), false)
    error_message = "cidr_block must be a /16 network address, such as 10.20.0.0/16."
  }
}

variable "availability_zones" {
  description = "Availability Zones to use, by name. Load balancers and RDS need at least two."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2 && length(var.availability_zones) <= 10
    error_message = "Give between 2 and 10 Availability Zones."
  }
}
