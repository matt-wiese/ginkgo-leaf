# 5. Rename the project to Ginkgo Leaf

- **Status:** Accepted
- **Date:** 2026-11-30

## Context

The shop is launching as Ginkgo Leaf, at ginkgo-leaf.com. The domain is already registered, with a Route 53 hosted zone. Until now the project, the repository and the plans used "Made in Edmonds" and madeinedmonds.com. No AWS resources carrying the old name exist yet.

## Decision

Use `ginkgo-leaf` wherever a name appears: the GitHub repository, the Terraform state bucket, AWS account names, resource tags, and the site domain `ginkgo-leaf.com`. ADRs 0001–0004 keep their original wording, because they record what was decided at the time.

## Consequences

- Renaming now is cheap. The state bucket and AWS accounts don't exist yet, and an S3 bucket's name can never be changed once it's created.
- GitHub redirects the old repository URL, but local clones should update their remote, and older documents still mention madeinedmonds.
- madeinedmonds.com is no longer needed. Decide whether to let it expire (turn off auto-renew in Route 53) and delete its hosted zone, which costs $0.50 a month.
