# 0007. DNS records and Terraform state across accounts

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

ADR 0006 put the `ginkgo-leaf.com` zone in the management account and the sites in the staging and production accounts, leaving open how each site gets its DNS records. Delegating a subdomain to each account would work for staging, but production lives at the apex, which can't be delegated. The zone also holds the email records, which no site should be able to change.

Terraform state needed a home too. Keeping every account's state in one bucket would let an admin of one account read another account's state.

## Decision

- The zone stays in the management account, managed by `infra/aws/dns` along with the email records.
- Each environment gets a writer role there (`ginkgo-leaf-dns-staging`, `ginkgo-leaf-dns-production`) that:
  - trusts only that account's Identity Center admin role;
  - may change only its own names: `staging.` and `*.staging.` for staging; the apex, `www.` and `_*.` (certificate validation) for production;
  - may write only A, AAAA and CNAME records, enforced with Route 53's record-name and record-type condition keys.
- Each site root reaches the zone through a second provider (`aws.dns`) that assumes its writer role. ACM certificates validate through the same role.
- Each account has its own state bucket (`state-bucket` module: versioned, encrypted, public access blocked, `prevent_destroy`) with S3 native locking (`use_lockfile`). Each account's bootstrap root keeps its own state in the bucket it created. The management account's bucket holds the organization, DNS and GitHub state.

## Consequences

- A mistake or compromise in one environment's Terraform can't touch the other environment's records, the email records or the zone itself.
- State never leaves its account, so running as root would need that account's profile. Using the wrong profile fails with an access error rather than writing anywhere.
- A new hostname takes two changes: allow it in `infra/aws/dns`, then use it in the environment.
- Resolves the open DNS question in ADR 0006.
