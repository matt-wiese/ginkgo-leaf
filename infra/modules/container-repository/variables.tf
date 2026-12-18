variable "name" {
  description = "Repository name, such as ginkgo-leaf-api."
  type        = string
}

variable "keep_images" {
  description = "How many of the most recent images to keep. Older ones are deleted."
  type        = number
  default     = 30

  validation {
    condition     = var.keep_images >= 1
    error_message = "keep_images must be at least 1."
  }
}
