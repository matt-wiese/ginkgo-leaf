# Identity Center runs from the management account, in its home region (us-west-2).
data "aws_ssoadmin_instances" "this" {}

locals {
  sso_instance_arn = one(data.aws_ssoadmin_instances.this.arns)
}

resource "aws_ssoadmin_permission_set" "read_only" {
  instance_arn     = local.sso_instance_arn
  name             = "ReadOnly"
  description      = "Look, don't touch: AWS managed ReadOnlyAccess."
  session_duration = "PT8H"
}

resource "aws_ssoadmin_managed_policy_attachment" "read_only" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.read_only.arn
  managed_policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Made by hand; read, not owned.
data "aws_ssoadmin_permission_set" "admin" {
  instance_arn = local.sso_instance_arn
  name         = "AdministratorAccess"
}

data "aws_identitystore_user" "owner" {
  identity_store_id = one(data.aws_ssoadmin_instances.this.identity_store_ids)

  alternate_identifier {
    unique_attribute {
      attribute_path  = "UserName"
      attribute_value = var.sso_username
    }
  }
}

locals {
  account_ids = {
    management = aws_organizations_organization.this.master_account_id
    staging    = aws_organizations_account.workload["staging"].id
    production = aws_organizations_account.workload["production"].id
  }

  permission_sets = {
    admin     = { arn = data.aws_ssoadmin_permission_set.admin.arn, name = data.aws_ssoadmin_permission_set.admin.name }
    read_only = { arn = aws_ssoadmin_permission_set.read_only.arn, name = aws_ssoadmin_permission_set.read_only.name }
  }

  # One line per grant. Management admin stays hand-made: it's how you run Terraform.
  owner_assignments = {
    "management-read-only" = { account = "management", permission_set = "read_only" }
    "staging-admin"        = { account = "staging", permission_set = "admin" }
    "staging-read-only"    = { account = "staging", permission_set = "read_only" }
    "production-admin"     = { account = "production", permission_set = "admin" }
    "production-read-only" = { account = "production", permission_set = "read_only" }
  }
}

resource "aws_ssoadmin_account_assignment" "owner" {
  for_each = local.owner_assignments

  instance_arn       = local.sso_instance_arn
  permission_set_arn = local.permission_sets[each.value.permission_set].arn

  principal_type = "USER"
  principal_id   = data.aws_identitystore_user.owner.user_id

  target_type = "AWS_ACCOUNT"
  target_id   = local.account_ids[each.value.account]

  # On destroy, assignments must go before the policy attachment. No reference says so.
  depends_on = [aws_ssoadmin_managed_policy_attachment.read_only]
}
