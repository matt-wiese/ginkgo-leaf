output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.this.name
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.this.name
}

output "security_group_id" {
  description = "The tasks' security group. The load balancer's rule will point at it."
  value       = aws_security_group.this.id
}

output "task_role_name" {
  description = "The API's own role, for adding permissions as the code needs them."
  value       = aws_iam_role.task.name
}
