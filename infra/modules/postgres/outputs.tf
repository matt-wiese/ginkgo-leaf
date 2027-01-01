output "identifier" {
  value = aws_db_instance.this.identifier
}

output "address" {
  description = "Host name to connect to. It resolves to a private address."
  value       = aws_db_instance.this.address
}

output "database_name" {
  value = aws_db_instance.this.db_name
}

output "admin_secret_arn" {
  description = "Secrets Manager secret holding the admin user's name and password. Not for the API, which gets its own user."
  value       = one(aws_db_instance.this.master_user_secret[*].secret_arn)
}
