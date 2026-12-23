output "vpc_id" {
  value = module.network.vpc_id
}

output "subnet_ids" {
  value = module.network.subnet_ids
}

output "nat_public_ip" {
  value = module.nat.public_ip
}

output "nat_autoscaling_group_name" {
  value = module.nat.autoscaling_group_name
}
