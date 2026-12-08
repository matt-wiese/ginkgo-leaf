output "state_bucket_name" {
  description = "Use as `bucket` in every production backend \"s3\" block."
  value       = module.state_bucket.bucket
}
