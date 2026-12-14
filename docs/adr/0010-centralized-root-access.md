# 0010. Centralized root access for member accounts

- **Status:** Accepted
- **Date:** 2026-12-13

## Context

Each member account has a root user, which IAM policies can't restrict. The deny-root SCP from ADR 0006 blocks root's actions but not its sign-in or password recovery, and the member accounts' root addresses have appeared in this public repository's history. AWS IAM can manage member accounts' root credentials centrally from the management account.

## Decision

- `infra/aws/organization` enables centralized root access (`RootCredentialsManagement` and `RootSessions`) and gives IAM trusted access in the organization.
- Member accounts have **no root password**, access keys, MFA devices or signing certificates, and **root password recovery is disabled**.
- Root-only tasks run from the management account as short privileged sessions (`sts:AssumeRoot`) scoped by an AWS task policy.
- The deny-root SCP exempts those sessions: it denies a root request only when `aws:AssumedRoot` is absent. This amends ADR 0006.
- The staging and production accounts existed before the feature was turned on. Closing recovery on them took one create-and-delete of the root login profile. Accounts created later start without root credentials.

## Consequences

- A member account's root address is useless to an attacker: there's **no password to phish and no recovery to start**.
- The management account is now the only way to act as root in a member account. SCPs don't apply to it, so its sign-ins rely on strong MFA.
- A task with no task policy that needs a full root sign-in means allowing password recovery for that account (recorded in CloudTrail) and removing the deny-root SCP attachment in a PR, then reversing both.
- "No password" (`get-login-profile` returning `NoSuchEntity`) doesn't prove recovery is off. The proof is a reset link that reports **password recovery as disabled**.
