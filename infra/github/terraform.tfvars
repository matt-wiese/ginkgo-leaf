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

  production = {
    AWS_ROLE_ARN    = "arn:aws:iam::002639037514:role/ginkgo-leaf-production-deploy"
    SITE_BUCKET     = "ginkgo-leaf-production-site"
    DISTRIBUTION_ID = "E3B0U11JLL5BB4"
    SITE_URL        = "https://ginkgo-leaf.com"
  }
}

api_targets = {
  staging = {
    API_PUSH_ROLE_ARN    = "arn:aws:iam::986629759298:role/ginkgo-leaf-staging-api-image-push"
    API_IMAGE_REPOSITORY = "986629759298.dkr.ecr.us-west-2.amazonaws.com/ginkgo-leaf-api"
    API_DEPLOY_ROLE_ARN  = "arn:aws:iam::986629759298:role/ginkgo-leaf-staging-api-deploy"
    API_CLUSTER          = "ginkgo-leaf-staging-api"
    API_SERVICE          = "ginkgo-leaf-staging-api"
  }
}
