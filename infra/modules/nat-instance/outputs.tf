output "public_ip" {
  description = "The address that all outbound traffic from the private subnets comes from."
  value       = aws_eip.this.public_ip
}

output "autoscaling_group_name" {
  value = aws_autoscaling_group.this.name
}

output "network_interface_id" {
  value = aws_network_interface.this.id
}

output "security_group_id" {
  value = aws_security_group.this.id
}
