# Centralized root access: the management account can audit and remove member
# accounts' root credentials and run root-only tasks as short, scoped sessions
# (sts:AssumeRoot). Member accounts can't recover a root password on their own.
resource "aws_iam_organizations_features" "this" {
  enabled_features = ["RootCredentialsManagement", "RootSessions"]

  # Needs IAM's trusted access, which the organization resource turns on.
  depends_on = [aws_organizations_organization.this]
}
