module "state_bucket" {
  source = "../../../modules/state-bucket"

  bucket_name = "ginkgo-leaf-staging-terraform-state"
}
