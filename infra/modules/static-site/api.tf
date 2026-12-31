# The API, served from the site's own domain under /api/* (ADR 0018).
locals {
  api_enabled = var.api_load_balancer != null
}

# CloudFront's way into the VPC: a network interface in the load balancer's private
# subnets. The first VPC origin in a VPC also creates the security group
# CloudFront-VPCOrigins-Service-SG, which the load balancer's inbound rule points at.
resource "aws_cloudfront_vpc_origin" "api" {
  count = local.api_enabled ? 1 : 0

  vpc_origin_endpoint_config {
    name                   = "${var.name}-api"
    arn                    = var.api_load_balancer.arn
    http_port              = 80
    https_port             = 443 # Required, but unused: the policy below is HTTP only.
    origin_protocol_policy = "http-only"

    # Also required, and also unused over HTTP.
    origin_ssl_protocols {
      items    = ["TLSv1.2"]
      quantity = 1
    }
  }
}

data "aws_cloudfront_cache_policy" "caching_disabled" {
  name = "Managed-CachingDisabled"
}

# Host is left out so the load balancer sees its own name, not the site's.
data "aws_cloudfront_origin_request_policy" "all_viewer_except_host" {
  name = "Managed-AllViewerExceptHostHeader"
}
