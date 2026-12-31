output "image_repository_url" {
  value = module.repository.url
}

output "image_push_role_arn" {
  value = aws_iam_role.image_push.arn
}

output "deploy_role_arn" {
  value = aws_iam_role.deploy.arn
}

output "cluster_name" {
  value = module.service.cluster_name
}

output "service_name" {
  value = module.service.service_name
}

output "log_group_name" {
  value = module.service.log_group_name
}

output "load_balancer_dns_name" {
  value = module.service.load_balancer_dns_name
}
