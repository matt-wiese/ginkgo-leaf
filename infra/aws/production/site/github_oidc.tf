# One GitHub OIDC provider per AWS account. Same module as staging, but this
# role trusts only jobs in the production environment (main + approval).
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

module "deploy_role" {
  source = "../../../modules/github-deploy-role"

  name                  = "ginkgo-leaf-production-deploy"
  oidc_provider_arn     = aws_iam_openid_connect_provider.github.arn
  github_subject_prefix = var.github_subject_prefix
  github_environment    = "production"
  bucket_arn            = module.site.bucket_arn
  distribution_arn      = module.site.distribution_arn
}
