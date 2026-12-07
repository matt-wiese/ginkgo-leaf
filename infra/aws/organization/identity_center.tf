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
