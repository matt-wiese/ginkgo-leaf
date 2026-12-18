output "name" {
  value = aws_ecr_repository.this.name
}

output "arn" {
  value = aws_ecr_repository.this.arn
}

output "url" {
  description = "Registry address plus repository name, for docker push and pull."
  value       = aws_ecr_repository.this.repository_url
}
