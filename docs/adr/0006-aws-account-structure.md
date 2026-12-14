# 0006. Separate AWS accounts for staging and production

- **Status:** Accepted
- **Date:** 2026-12-06

## Context

Everything began in one AWS account that also holds the domain registration and the Route 53 zone. Running staging and production side by side there would let a test mistake, a runaway cost or a leaked credential reach the live shop. Standard practice is one account per environment under AWS Organizations, with people signing in through IAM Identity Center instead of IAM users.

## Decision

- The existing account becomes the organization's management account. It holds only organization-wide things: billing, Identity Center, the `ginkgo-leaf.com` zone and Terraform state. No workloads run in it.
- `ginkgo-leaf-staging` and `ginkgo-leaf-production` sit in a Workloads OU. Their root emails are plus-addresses kept out of this repo.
- People sign in only through Identity Center, with AdministratorAccess and ReadOnly in each account. The management account's admin assignment stays hand-made, so no Terraform change can remove the access Terraform runs with.
- SCPs on the Workloads OU deny leaving the organization and any action by a root user.
- `OrganizationAccountAccessRole` stays in each member account for break-glass use only.
- One monthly budget and one AWS services anomaly monitor, both in the management account, watch the whole bill.
- `infra/aws/organization` manages all of this. Member accounts have `prevent_destroy` and `close_on_deletion = false`.

## Consequences

- Staging can't touch production: separate IAM, quotas and bill line items.
- One sign-in with short-lived credentials; no IAM users or long-lived keys.
- SCPs never apply to the management account, so its safety rests on Identity Center, MFA and keeping workloads out of it.
- More wiring later: CI needs a deploy role in each account (GitHub OIDC), and the site's DNS records live in the management account's zone, leaving a future decision between cross-account access or delegated subdomains.
