# --- Member accounts can't leave the organization ------------------------------
data "aws_iam_policy_document" "deny_leave_organization" {
  statement {
    sid       = "DenyLeaveOrganization"
    effect    = "Deny"
    actions   = ["organizations:LeaveOrganization"]
    resources = ["*"]
  }
}

resource "aws_organizations_policy" "deny_leave_organization" {
  name        = "deny-leave-organization"
  description = "Member accounts can't remove themselves from the organization."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.deny_leave_organization.json

  # SCPs must be switched on at the root first. Nothing here references the
  # organization, so the order has to be stated (T3).
  depends_on = [aws_organizations_organization.this]
}

# --- Root users of member accounts can't act -------------------------------------
# Break-glass: to do a root-only task (e.g. closing an account), remove the
# attachment below in a PR, do the task, then restore it.
#
# Root-only tasks run from the management account with sts:AssumeRoot, which the
# condition below exempts (ADR 0010). Only a task that needs a full root sign-in
# means removing the attachment below in a PR, doing the task, then restoring it.
data "aws_iam_policy_document" "deny_root_user" {
  statement {
    sid       = "DenyRootUser"
    effect    = "Deny"
    actions   = ["*"]
    resources = ["*"]

    condition {
      test     = "StringLike"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::*:root"]
    }

    # Privileged sessions started from the management account (sts:AssumeRoot) set
    # aws:AssumedRoot; direct root sign-ins don't. Deny only when it's absent.
    condition {
      test     = "Null"
      variable = "aws:AssumedRoot"
      values   = ["true"]
    }
  }
}

resource "aws_organizations_policy" "deny_root_user" {
  name        = "deny-root-user"
  description = "Root users of member accounts can't take any action."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.deny_root_user.json

  depends_on = [aws_organizations_organization.this]
}

# --- Attach both to Workloads (staging and production) ---------------------------
resource "aws_organizations_policy_attachment" "workloads_deny_leave_organization" {
  policy_id = aws_organizations_policy.deny_leave_organization.id
  target_id = aws_organizations_organizational_unit.workloads.id
}

resource "aws_organizations_policy_attachment" "workloads_deny_root_user" {
  policy_id = aws_organizations_policy.deny_root_user.id
  target_id = aws_organizations_organizational_unit.workloads.id
}
