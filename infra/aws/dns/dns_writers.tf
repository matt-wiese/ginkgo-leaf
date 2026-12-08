# Each environment's tf runs in its own account but writes its records
# into this zone by assuming a role here that can touch only its own names.

data "aws_organizations_organization" "this" {}

locals {
  account_ids = { for account in data.aws_organizations_organization.this.accounts : account.name => account.id }

  dns_writers = {
    staging = {
      account_id = local.account_ids["ginkgo-leaf-staging"]
      record_names = [
        "staging.${var.domain_name}",   # the site
        "*.staging.${var.domain_name}", # certificate validation: _<token>.staging...
      ]
    }
    production = {
      account_id = local.account_ids["ginkgo-leaf-production"]
      record_names = [
        var.domain_name,          # the site, at the apex
        "www.${var.domain_name}", # redirects to the apex
        "_*.${var.domain_name}",  # certificate validation
      ]
    }
  }
}

data "aws_iam_policy_document" "dns_writer_trust" {
  for_each = local.dns_writers

  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${each.value.account_id}:root"]
    }

    # Only that account's Identity Center admin role, not everything in it.
    condition {
      test     = "ArnLike"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::${each.value.account_id}:role/aws-reserved/sso.amazonaws.com/*AWSReservedSSO_AdministratorAccess_*"]
    }
  }
}

data "aws_iam_policy_document" "dns_writer" {
  for_each = local.dns_writers

  # Look up the zone's name and read the records back
  statement {
    sid       = "ReadZone"
    actions   = ["route53:GetHostedZone", "route53:ListResourceRecordSets"]
    resources = [aws_route53_zone.main.arn]
  }

  # Poll until a change has reached every Route 53 name server
  statement {
    sid       = "WaitForChanges"
    actions   = ["route53:GetChange"]
    resources = ["arn:aws:route53:::change/*"]
  }

  # The actual write, limited to these names and to A, AAAA and CNAME records
  statement {
    sid       = "ChangeOwnRecordsOnly"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [aws_route53_zone.main.arn]

    condition {
      test     = "ForAllValues:StringLike"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = each.value.record_names
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsRecordTypes"
      values   = ["A", "AAAA", "CNAME"]
    }
  }
}

resource "aws_iam_role" "dns_writer" {
  for_each = local.dns_writers

  name               = "ginkgo-leaf-dns-${each.key}"
  description        = "Lets ${each.key} Terraform change only its own records in ${var.domain_name}."
  assume_role_policy = data.aws_iam_policy_document.dns_writer_trust[each.key].json
}

resource "aws_iam_role_policy" "dns_writer" {
  for_each = local.dns_writers

  name   = "own-records-only"
  role   = aws_iam_role.dns_writer[each.key].id
  policy = data.aws_iam_policy_document.dns_writer[each.key].json
}
