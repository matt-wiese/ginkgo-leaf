output "bucket_name" {
  description = "Content bucket; the deploy workflow uploads here."
  value       = aws_s3_bucket.this.id
}

output "distribution_id" {
  description = "For cache invalidations after a deploy."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "For IAM policies scoped to this distribution."
  value       = aws_cloudfront_distribution.this.arn
}

output "distribution_domain_name" {
  description = "The dxxxx.cloudfront.net address; the target for DNS alias records."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "certificate_arn" {
  description = "Issued ACM certificate (us-east-1) for the distribution."
  value       = aws_acm_certificate_validation.this.certificate_arn
}

output "url" {
  description = "The site's main address."
  value       = "https://${var.domain_names[0]}"
}

output "bucket_arn" {
  description = "Content bucket ARN, for deploy permissions."
  value       = aws_s3_bucket.this.arn
}

output "fonts_bucket_name" {
  description = "Where to upload licensed fonts (null when not enabled)."
  value       = one(aws_s3_bucket.fonts[*].id)
}

output "basic_auth_kvs_arn" {
  description = "KeyValueStore holding the login hash (null when basic_auth is off)."
  value       = one(aws_cloudfront_key_value_store.auth[*].arn)
}
