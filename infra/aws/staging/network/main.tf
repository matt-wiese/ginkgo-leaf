# Staging's network. Other roots look it up by tag: Name for the VPC, Tier for the
# subnets.

module "network" {
  source = "../../../modules/network"

  # Production will get 10.30.0.0/16. Ranges that never overlap can always be
  # connected later; overlapping ones can't.
  name               = "ginkgo-leaf-staging"
  cidr_block         = "10.20.0.0/16"
  availability_zones = ["us-west-2a", "us-west-2b"]
}

# Outbound internet for the private tier, through a NAT instance in the first zone.
module "nat" {
  source = "../../../modules/nat-instance"

  name               = "ginkgo-leaf-staging-nat"
  vpc_id             = module.network.vpc_id
  subnet_id          = module.network.subnet_ids.public[0]
  route_table_id     = module.network.route_table_ids.private
  client_cidr_blocks = module.network.subnet_cidr_blocks.private
}
