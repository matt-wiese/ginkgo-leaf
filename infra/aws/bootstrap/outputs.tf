output "state_bucket_name" {
  description = "Use as `bucket` in every backend \"s3\" block."
  value       = aws_s3_bucket.state.bucket
}
