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
}
