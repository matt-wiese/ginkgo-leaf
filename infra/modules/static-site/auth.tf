resource "aws_cloudfront_key_value_store" "auth" {
  count   = var.basic_auth ? 1 : 0
  name    = "${var.name}-auth"
  comment = "Basic auth credential hash for ${var.name}. Set with the CLI, never in Terraform."
}

resource "aws_cloudfront_function" "basic_auth" {
  count   = var.basic_auth ? 1 : 0
  name    = "${var.name}-basic-auth"
  comment = "Require HTTP Basic auth for ${var.name}."
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = file("${path.module}/functions/basic-auth.js")

  key_value_store_associations = [aws_cloudfront_key_value_store.auth[0].arn]
}

resource "aws_cloudfront_function" "redirect_to_primary" {
  count   = var.redirect_to_primary ? 1 : 0
  name    = "${var.name}-redirect-to-primary"
  comment = "301 other hostnames to ${var.domain_names[0]}."
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = templatefile("${path.module}/functions/redirect-to-primary.js.tftpl", { primary = var.domain_names[0] })
}
