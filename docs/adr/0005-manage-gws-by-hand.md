# 5. Manage Google Workspace by hand, not with Terraform

- **Status:** Accepted
- **Date:** 2026-12-05

## Context

Google Workspace hosts the ginkgo-leaf.com mailbox: one user and three aliases, rarely changed. The same mailbox receives the root email of every AWS account.

The only Workspace Terraform provider, `hashicorp/googleworkspace`, was archived on June 30, 2025; its last release, v0.7.0, dates from June 2022. It signs in with a service account key that impersonates an administrator.

## Decision

- Manage Workspace users, aliases and settings in the Admin console.
- Keep the email DNS records (verification, MX, SPF, DKIM, DMARC) in Terraform, in `infra/aws/dns`.
- Harden the admin account: a security key or passkey for 2-Step Verification, and recovery options outside ginkgo-leaf.com.

## Consequences

- No unmaintained provider, and no long-lived key that could read all mail or reset AWS root passwords.
- Workspace changes aren't reviewed in pull requests or checked for drift. Acceptable at this size.
- Revisit when a second person joins or the configuration grows. Options then: Google Groups through the maintained `hashicorp/google` provider (Cloud Identity), or admin scripts run from GitHub Actions with keyless Workload Identity Federation.
