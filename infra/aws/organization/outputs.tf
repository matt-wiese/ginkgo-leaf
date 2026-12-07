output "organization_id" {
  description = "The organization's ID."
  value       = aws_organizations_organization.this.id
}

output "root_id" {
  description = "The root container; OUs and root-level policies hang from it."
  value       = aws_organizations_organization.this.roots[0].id
}

output "workloads_ou_id" {
  description = "The OU that holds the staging and production accounts."
  value       = aws_organizations_organizational_unit.workloads.id
}

output "account_ids" {
  description = "Account IDs of the workload accounts."
  value       = { for key, account in aws_organizations_account.workload : key => account.id }
}

output "aws_cli_profiles" {
  description = "Paste into ~/.aws/config: one profile per Identity Center assignment."
  value = join("\n", [
    for assignment in values(local.owner_assignments) : <<-EOT
      [profile gl-${assignment.account}${assignment.permission_set == "read_only" ? "-readonly" : ""}]
      sso_session    = ginkgo-leaf
      sso_account_id = ${local.account_ids[assignment.account]}
      sso_role_name  = ${local.permission_sets[assignment.permission_set].name}
      region         = ${var.region}
      output         = json
    EOT
  ])
}
