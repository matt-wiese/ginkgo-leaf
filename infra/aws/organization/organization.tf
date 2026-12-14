resource "aws_organizations_organization" "this" {
  feature_set = "ALL"

  # AWS services trusted to act across all accounts. Must list exactly what's
  # enabled today, or Terraform removes the missing ones.
  aws_service_access_principals = [
    "sso.amazonaws.com", # IAM Identity Center
    "iam.amazonaws.com", # centralized root access
    "sso.amazonaws.com", # IAM Identity Center
  ]

  # Guardrail policies for member accounts. Turning this on attaches the
  # AWS-managed FullAWSAccess policy to the root.
  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id
}
