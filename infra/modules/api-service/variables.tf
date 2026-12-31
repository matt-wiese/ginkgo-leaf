variable "name" {
  description = "Name of the cluster, service and everything that goes with them, such as ginkgo-leaf-staging-api."
  type        = string

  # The load balancer and target group names have the strictest rules.
  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,30}[a-z0-9])?$", var.name))
    error_message = "name must be at most 32 lowercase letters, digits and hyphens, not starting or ending with a hyphen."
  }
}

variable "vpc_id" {
  description = "VPC to run in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets for the tasks: the private tier."
  type        = list(string)
}

variable "image" {
  description = "Image a new service starts with: repository URL and tag, such as …/ginkgo-leaf-api:<commit SHA>. Deployments change it later."
  type        = string
}

variable "repository_arn" {
  description = "ARN of the ECR repository the image comes from. The execution role can pull only from it."
  type        = string
}

variable "container_port" {
  description = "Port the API listens on inside the container (the image's PORT)."
  type        = number
  default     = 3000
}

# Fargate accepts only certain pairs. 256 CPU units (a quarter vCPU) allows 512–2048 MiB.
variable "cpu" {
  description = "CPU units for the task (1024 = one vCPU)."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory for the task, in MiB."
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "How many tasks to keep running."
  type        = number
  default     = 1
}

variable "capacity_provider" {
  description = "FARGATE (on demand) or FARGATE_SPOT (spare capacity, cheaper, can be stopped with two minutes' warning)."
  type        = string
  default     = "FARGATE"

  validation {
    condition     = contains(["FARGATE", "FARGATE_SPOT"], var.capacity_provider)
    error_message = "capacity_provider must be FARGATE or FARGATE_SPOT."
  }
}

variable "log_retention_days" {
  description = "How long CloudWatch keeps the API's logs."
  type        = number
  default     = 30
}
