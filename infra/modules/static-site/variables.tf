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

variable "noindex" {
  description = "Ask search engines not to index this site (X-Robots-Tag). Use for non-production."
  type        = bool
  default     = false
}

variable "hsts_max_age_seconds" {
  description = "How long browsers remember to use HTTPS only."
  type        = number
  default     = 31536000 # one year
}

variable "content_security_policy" {
  description = "Content-Security-Policy header. Extend it per site when pages load from other origins."
  type        = string
  default     = "default-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'"
}

variable "fonts_bucket_name" {
  description = "Private bucket for licensed web fonts, served at /fonts/*. Its files are uploaded by hand and never live in Git. Null to skip."
  type        = string
  default     = null
}

variable "basic_auth" {
  description = "Require HTTP Basic auth on every request (non-production). The credential is set out of band in the KeyValueStore, never in Terraform."
  type        = bool
  default     = false
}

variable "redirect_to_primary" {
  description = "301 every hostname other than domain_names[0] (www, the cloudfront.net name) to domain_names[0]."
  type        = bool
  default     = false

  validation {
    condition     = !(var.redirect_to_primary && var.basic_auth)
    error_message = "redirect_to_primary and basic_auth both need the single viewer-request function slot; enable one."
  }
}

variable "api_load_balancer" {
  description = "Internal load balancer that serves /api/*, reached through a CloudFront VPC origin. Null to skip."
  type = object({
    arn      = string
    dns_name = string
  })
  default = null
}
