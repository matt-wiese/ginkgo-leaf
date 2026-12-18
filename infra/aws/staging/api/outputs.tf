output "image_repository_url" {
  value = module.repository.url
}

output "image_push_role_arn" {
  value = aws_iam_role.image_push.arn
}
