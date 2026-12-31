output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.this.name
}

output "service_arn" {
  description = "For IAM policies scoped to this service."
  value       = aws_ecs_service.this.arn
}

output "task_definition_arn_without_revision" {
  description = "The task definition's ARN up to its name. Add :* to match every revision in an IAM policy."
  value       = aws_ecs_task_definition.this.arn_without_revision
}

output "execution_role_arn" {
  description = "The role ECS uses to pull the image and write logs. A deploy role must be able to pass it."
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "The API's own role. A deploy role must be able to pass it."
  value       = aws_iam_role.task.arn
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.this.name
}

output "security_group_id" {
  description = "The tasks' security group. The load balancer's outbound rule points at it."
  value       = aws_security_group.this.id
}

output "task_role_name" {
  description = "The API's own role, for adding permissions as the code needs them."
  value       = aws_iam_role.task.name
}

output "load_balancer_arn" {
  value = aws_lb.this.arn
}

output "load_balancer_dns_name" {
  value = aws_lb.this.dns_name
}

output "load_balancer_security_group_id" {
  description = "The load balancer's security group. The root module adds CloudFront's inbound rule to it."
  value       = aws_security_group.load_balancer.id
}
