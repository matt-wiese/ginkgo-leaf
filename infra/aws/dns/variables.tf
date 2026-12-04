variable "region" {
  description = "AWS Region for the provider. Route 53 itself is global."
  type        = string
  default     = "us-west-2"
}

variable "management_account_id" {
  description = "12-digit ID of the management account, where the domain and zone live."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.management_account_id))
    error_message = "management_account_id must be a 12-digit AWS account ID."
  }
}

variable "domain_name" {
  description = "The shop's domain."
  type        = string
  default     = "ginkgo-leaf.com"
}

variable "hosted_zone_id" {
  description = "ID of the hosted zone Route 53 created when the domain was registered."
  type        = string

  validation {
    condition     = can(regex("^Z[A-Z0-9]+$", var.hosted_zone_id))
    error_message = "hosted_zone_id looks like Z0123456789ABCDEFGHIJ (without /hostedzone/)."
  }
}

variable "google_site_verification" {
  description = "Code from the Google Workspace setup tool, without the 'google-site-verification=' prefix. Not secret: it's published in DNS."
  type        = string
}

variable "google_dkim_public_key" {
  description = "Google Workspace DKIM TXT value (starts with v=DKIM1). Public by design: it's published in DNS."
  type        = string

  validation {
    condition     = startswith(var.google_dkim_public_key, "v=DKIM1;")
    error_message = "Paste the whole TXT value from the Admin console, starting with v=DKIM1;"
  }
}

variable "dmarc_policy" {
  description = "What receivers do with mail that fails DMARC: none (report only), quarantine (spam folder), reject."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "quarantine", "reject"], var.dmarc_policy)
    error_message = "dmarc_policy must be none, quarantine or reject."
  }
}
