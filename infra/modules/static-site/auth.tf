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
