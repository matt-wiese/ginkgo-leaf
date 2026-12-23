# One environment's VPC: three tiers of subnets, one subnet per tier in each
# Availability Zone. With a /16 such as 10.20.0.0/16, the third octet tells you the
# tier and the zone:
#
#   public    10.20.0.0/24   10.20.1.0/24   default route to the internet gateway
#   private   10.20.10.0/24  10.20.11.0/24  not reachable from the internet
#   isolated  10.20.20.0/24  10.20.21.0/24  no route out of the VPC at all

locals {
  # Third octet of a tier's first subnet. Each zone adds one.
  tier_offsets = {
    public   = 0
    private  = 10
    isolated = 20
  }

  # "private-us-west-2a" => { tier = "private", zone = "us-west-2a", cidr = "10.20.10.0/24" }
  subnets = merge([
    for tier, offset in local.tier_offsets : {
      for index, zone in var.availability_zones : "${tier}-${zone}" => {
        tier = tier
        zone = zone
        cidr = cidrsubnet(var.cidr_block, 8, offset + index)
      }
    }
  ]...)
}

resource "aws_vpc" "this" {
  cidr_block = var.cidr_block

  # Both are needed for resources to get DNS names inside the VPC, and for private
  # endpoints to answer to their usual AWS service names.
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = var.name
  }
}

# The VPC's door to the internet. Only subnets whose route table points at it can use
# it. CloudFront VPC origins also require one, even for a load balancer in a private
# subnet.
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = var.name
  }
}

resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id            = aws_vpc.this.id
  availability_zone = each.value.zone
  cidr_block        = each.value.cidr

  # No subnet hands out public IPs by default. Anything that needs one asks for it.
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name}-${each.key}"
    Tier = each.value.tier
  }
}

# One route table per tier, shared by that tier's subnets. Each starts with only the
# "local" route, for traffic inside the VPC.
resource "aws_route_table" "this" {
  for_each = local.tier_offsets

  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name}-${each.key}"
    Tier = each.key
  }
}

resource "aws_route_table_association" "this" {
  for_each = local.subnets

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.this[each.value.tier].id
}

# This route is what makes the public tier public.
resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.this["public"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# Every VPC comes with a "default" security group that lets its members reach each
# other and anywhere outside. Adopting it with no rules removes them all, so anything
# put in it by mistake can't talk at all (Security Hub control EC2.2).
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name}-default-unused"
  }
}

data "aws_region" "current" {}

# A free, private path to S3 for the private tier. ECR stores image layers in S3, so
# pulling an image doesn't go through the NAT.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.this["private"].id]

  tags = {
    Name = "${var.name}-s3"
  }
}
