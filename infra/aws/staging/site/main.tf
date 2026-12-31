# The API's load balancer, from infra/aws/staging/api, found by its name. That root has
# to be applied first.
data "aws_lb" "api" {
  name = "ginkgo-leaf-staging-api"
}

module "site" {
  source = "../../../modules/static-site"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.dns       = aws.dns
  }

  name              = "ginkgo-leaf-staging"
  bucket_name       = "ginkgo-leaf-staging-site"
  domain_names      = ["staging.ginkgo-leaf.com"]
  zone_id           = var.dns_zone_id
  noindex           = true
  basic_auth        = true
  fonts_bucket_name = "ginkgo-leaf-staging-fonts"

  api_load_balancer = {
    arn      = data.aws_lb.api.arn
    dns_name = data.aws_lb.api.dns_name
  }
}
