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

variable "domain_names" {
  description = "Names the site answers on. The first is the certificate's main name; the rest are alternative names."
  type        = list(string)

  validation {
    condition     = length(var.domain_names) > 0
    error_message = "Give at least one domain name."
  }
}

variable "zone_id" {
  description = "Route 53 hosted zone for domain_names, reached through the aws.dns provider."
  type        = string
}
