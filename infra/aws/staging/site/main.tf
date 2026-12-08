module "site" {
  source = "../../../modules/static-site"

  name        = "ginkgo-leaf-staging"
  bucket_name = "ginkgo-leaf-staging-site"
}
