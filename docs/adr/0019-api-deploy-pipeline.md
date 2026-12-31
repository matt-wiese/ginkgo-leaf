# 0019. Deploying the API from GitHub Actions

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

A merge that changes the API already builds, tests and pushes an image (ADR 0015). Running it still takes a second PR to change `image_tag`, and a `terraform apply` by hand (ADR 0017). Staging should run what's on `main` without either, as it does for the storefront (ADR 0012).

Terraform and the pipeline can't both decide which image runs, or each would undo the other. The options were:

- the pipeline runs `terraform apply`, which needs a role that can change all of the API's infrastructure;
- the pipeline changes the running image directly, and Terraform stops tracking it.

## Decision

- **Terraform owns the settings, and the pipeline owns the image.** Terraform defines the task definition: CPU, memory, roles, health check, logging and hardening. The service ignores changes to `task_definition`, so an apply never changes what's running.
- **A deployment copies the newest task definition revision, changes only its image,** registers that as a new revision and points the service at it. The script is `api/scripts/deploy-image.sh`.
- **`deploy-api.yml` replaces `api-image.yml`.** Its first job builds, tests and pushes the image, as before. Its second job deploys it to staging. Runs queue instead of overlapping, so an older commit can't finish last.
- **A deployment counts as successful only if:**
  - ECS reports the new revision's rollout as `COMPLETED`. If the circuit breaker rolls it back, the job fails;
  - `/api/health` on the public URL returns 401 without the login, and reports the new commit with it.
- **A deploy role of its own,** separate from the push role. It trusts only jobs in the GitHub `staging` environment. It can register revisions of this one task definition, update this one service, and pass the two task roles to ECS tasks.
- **`image_tag` stays, only for creating the service.** A new service needs an image to start with.

## Consequences

- API changes reach staging a few minutes after a merge, with no PR to change `image_tag`.
- A settings change in Terraform needs two steps: apply it, then run the deploy workflow by hand. Until then, the service keeps its old settings.
- To roll back, re-run the workflow run of an older commit. Its image is still in the registry unless 30 newer ones have replaced it.
- `terraform plan` no longer shows which version is running. `/api/health` does.
- Whoever can run a job in the `staging` environment can run any image with the API's permissions. The environment accepts only `main`, which changes only through PRs that pass CI.
- Production gets its own workflow, started by hand and approved, that deploys an image staging has already run. That's decided when production hosting is built.
- Amends ADR 0015 (the workflow) and ADR 0017 (what decides the running image).
