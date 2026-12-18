variable "deploy_targets" {
  description = "Per-environment values the deploy workflow reads, copied from each infra/aws/<env>/site output."
  type = map(object({
    AWS_ROLE_ARN    = string
    SITE_BUCKET     = string
    DISTRIBUTION_ID = string
    SITE_URL        = string
  }))
}

variable "api_image_targets" {
  description = "Per-environment values the API image workflow reads, copied from each infra/aws/<env>/api output."
  type = map(object({
    API_PUSH_ROLE_ARN    = string
    API_IMAGE_REPOSITORY = string
  }))
  default = {}
}

locals {
  # Flatten every { env => { NAME => value } } input into one entry per variable:
  # "staging/SITE_BUCKET" => { environment = "staging", name = "SITE_BUCKET", value = "..." }
  # The keys don't depend on which input a variable came from, so adding an input
  # never replaces existing variables.
  deploy_variables = merge(flatten([
    for targets in [var.deploy_targets, var.api_image_targets] : [
      for environment, values in targets : {
        for name, value in values : "${environment}/${name}" => {
          environment = environment
          name        = name
          value       = value
        }
      }
    ]
  ])...)
}

resource "github_actions_environment_variable" "deploy" {
  for_each = local.deploy_variables

  repository    = github_repository.site.name
  environment   = each.value.environment
  variable_name = each.value.name
  value         = each.value.value
}
