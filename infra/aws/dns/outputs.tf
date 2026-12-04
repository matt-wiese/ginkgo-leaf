output "zone_id" {
  description = "Hosted zone ID, for DNS records in this module."
  value       = aws_route53_zone.main.zone_id
}

output "name_servers" {
  description = "Must match the name servers on the domain registration."
  value       = aws_route53_zone.main.name_servers
}
