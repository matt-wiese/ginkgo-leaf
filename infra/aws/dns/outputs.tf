output "zone_id" {
  description = "Hosted zone ID, for DNS records in this module."
  value       = aws_route53_zone.main.zone_id
}

output "name_servers" {
  description = "Must match the name servers on the domain registration."
  value       = aws_route53_zone.main.name_servers
}

output "dns_writer_role_arns" {
  description = "Role each environment assumes to manage its own records in this zone."
  value       = { for env, role in aws_iam_role.dns_writer : env => role.arn }
}
