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
