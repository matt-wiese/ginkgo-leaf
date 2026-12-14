module "site" {
  source = "../../../modules/static-site"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.dns       = aws.dns
  }

  name                = "ginkgo-leaf-production"
  bucket_name         = "ginkgo-leaf-production-site"
  fonts_bucket_name   = "ginkgo-leaf-production-fonts"
  domain_names        = ["ginkgo-leaf.com", "www.ginkgo-leaf.com"]
  zone_id             = var.dns_zone_id
  redirect_to_primary = true
}
