locals {
  workload_accounts = {
    staging    = "ginkgo-leaf-staging"
    production = "ginkgo-leaf-production"
  }
}

resource "aws_organizations_account" "workload" {
  for_each = local.workload_accounts

  name      = each.value
  email     = replace(var.owner_email, "@", "+aws-${each.key}@") # matt+aws-staging@ginkgo-leaf.com
  parent_id = aws_organizations_organizational_unit.workloads.id

  # The management account's fallback way in. Everyday access is Identity Center.
  role_name                  = "OrganizationAccountAccessRole"
  iam_user_access_to_billing = "ALLOW"
  # Removing this resource only detaches the account; it never closes it.
  close_on_deletion = false

  lifecycle {
    # prevent_destroy: any plan that would delete or replace an account fails.
    # ignore_changes: role_name can't be read back from AWS, and the email
    # lives in a file only your laptop has.
    prevent_destroy = true
    ignore_changes  = [role_name, email]
  }
}
