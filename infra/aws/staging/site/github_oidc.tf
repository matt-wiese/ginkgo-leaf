# One GitHub OIDC provider per AWS account. Other roots in this account (such as
# infra/aws/staging/api) read it with a data source, so this root must exist first.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

module "deploy_role" {
  source = "../../../modules/github-deploy-role"

  name                  = "ginkgo-leaf-staging-deploy"
  oidc_provider_arn     = aws_iam_openid_connect_provider.github.arn
  github_subject_prefix = var.github_subject_prefix
  github_environment    = "staging"
  bucket_arn            = module.site.bucket_arn
  distribution_arn      = module.site.distribution_arn
}
