module "state_bucket" {
  source = "../../../modules/state-bucket"

  bucket_name = "ginkgo-leaf-production-terraform-state"
}
