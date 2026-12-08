output "bucket" {
  description = "State bucket name, for backend blocks."
  value       = aws_s3_bucket.this.id
}

output "arn" {
  description = "State bucket ARN, for policies."
  value       = aws_s3_bucket.this.arn
}
