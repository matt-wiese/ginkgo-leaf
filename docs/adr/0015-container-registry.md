# 0015. Container registry: ECR in each environment's account

- **Status:** Accepted. Amended by ADR 0019 (`deploy-api.yml` replaces `api-image.yml`).
- **Date:** 2026-12-17

## Context

The API image (ADR 0014) needs a registry that ECS can pull from. The options were:

- GitHub's registry (GHCR), which would mean storing registry credentials for ECS to use;
- a shared registry in a separate "artifacts" account, which is one more account to run;
- Amazon ECR in each environment's own account.

## Decision

- **ECR, one repository per environment account,** defined by the `container-repository` module. Staging's is first (`infra/aws/staging/api`). This matches the per-account site buckets, and ECS pulls from ECR with its own IAM role, so no registry credentials exist anywhere.
- **Tags are commit SHAs and are immutable,** so a tag always means the same image.
- **Housekeeping:** images are scanned when pushed (basic scanning, set registry-wide in each environment's root). A lifecycle policy deletes untagged images after a day and keeps the 30 most recent.
- **A dedicated push role.** It trusts only jobs in the GitHub `staging` environment, and it may only push to and read this repository, plus sign in to the registry, an action that can't be limited to one repository.
- **`api-image.yml`** runs on each push to `main` that changes the API. It builds the image, runs the same smoke test as CI (`api/scripts/smoke-test-image.sh`) on that exact image, and then pushes it. A re-run finds the tag already there and does nothing.
- **The workflow's settings come from the `staging` environment's variables,** managed in `infra/github`.

## Consequences

- Production gets its own repository when production hosting is built. Promotion will copy an image by digest from staging's repository to production's, so production runs the same bytes. This follows ADR 0012, and the details will be decided then.
- Images are built for arm64, natively, on GitHub's arm64 runners (free for public repositories). ECS runs them on Graviton, which costs about 20% less than x86 on Fargate. An Apple silicon Mac builds the same architecture locally.
- Staging keeps 30 images. Production's lifecycle policy must never delete the image that's running.
- `infra/aws/staging/api` reads the GitHub OIDC provider managed by `infra/aws/staging/site`, so the site root has to exist first.
