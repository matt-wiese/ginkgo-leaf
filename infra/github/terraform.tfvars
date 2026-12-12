# root module's variables. This file is loaded automatically.
# Nothing secret belongs here: this file is committed.
github_owner = "matt-wiese"

deploy_targets = {
  staging = {
    AWS_ROLE_ARN    = "arn:aws:iam::986629759298:role/ginkgo-leaf-staging-deploy"
    SITE_BUCKET     = "ginkgo-leaf-staging-site"
    DISTRIBUTION_ID = "E37BTE58VEUDQW"
    SITE_URL        = "https://staging.ginkgo-leaf.com"
  }
}
