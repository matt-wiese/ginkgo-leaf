variable "name" {
  description = "Short name for this site, used in resource names and comments (e.g. ginkgo-leaf-staging)."
  type        = string
}

variable "bucket_name" {
  description = "Globally unique name of the private content bucket."
  type        = string
}

variable "price_class" {
  description = "CloudFront edge locations to use. PriceClass_100 is North America and Europe, the cheapest."
  type        = string
  default     = "PriceClass_100"
}
