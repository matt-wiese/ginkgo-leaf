output "role_arn" {
  description = "Set as the workflow's role-to-assume."
  value       = aws_iam_role.this.arn
}
