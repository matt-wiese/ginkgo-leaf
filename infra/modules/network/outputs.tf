output "vpc_id" {
  value = aws_vpc.this.id
}

output "subnet_ids" {
  description = "Subnet IDs by tier (public, private, isolated), in the order of availability_zones."
  value = {
    for tier in keys(local.tier_offsets) : tier => [
      for zone in var.availability_zones : aws_subnet.this["${tier}-${zone}"].id
    ]
  }
}

output "subnet_cidr_blocks" {
  description = "Subnet ranges by tier (public, private, isolated), in the order of availability_zones."
  value = {
    for tier in keys(local.tier_offsets) : tier => [
      for zone in var.availability_zones : local.subnets["${tier}-${zone}"].cidr
    ]
  }
}

output "route_table_ids" {
  description = "Route table IDs by tier (public, private, isolated)."
  value       = { for tier, table in aws_route_table.this : tier => table.id }
}
