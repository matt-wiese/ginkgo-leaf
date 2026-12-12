variable "deploy_targets" {
  description = "Per-environment values the deploy workflow reads, copied from each infra/aws/<env>/site output."
  type = map(object({
    AWS_ROLE_ARN    = string
    SITE_BUCKET     = string
    DISTRIBUTION_ID = string
    SITE_URL        = string
  }))
}

locals {
  # Flatten { env => { NAME => value } } into one entry per variable:
  # "staging/SITE_BUCKET" => { environment = "staging", name = "SITE_BUCKET", value = "..." }
  deploy_variables = merge([
    for environment, values in var.deploy_targets : {
      for name, value in values : "${environment}/${name}" => {
        environment = environment
        name        = name
        value       = value
      }
    }
  ]...)
}

resource "github_actions_environment_variable" "deploy" {
  for_each = local.deploy_variables

  repository    = github_repository.site.name
  environment   = each.value.environment
  variable_name = each.value.name
  value         = each.value.value
}
