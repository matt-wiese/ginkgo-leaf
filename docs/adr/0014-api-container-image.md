# 0014. The API's container image

- **Status:** Accepted
- **Date:** 2026-12-17

## Context

ECS runs containers, so the API (ADR 0013) needs an image. It should be small, run without root, contain only what production needs, and stop cleanly when ECS replaces it.

## Decision

- **Base image:** `node:26-slim` (Debian, glibc), pinned by digest and kept current by Dependabot. It's pulled from Docker Hub, which doesn't rate-limit public images on GitHub-hosted runners. AWS's mirror on ECR Public was tried and dropped: it limits anonymous downloads by IP address, and hosted runners share theirs, so builds failed on other people's traffic. Distroless would be smaller and has no shell, which also makes it harder to debug. Alpine uses musl, which some native modules handle badly. Slim is the middle ground for now.
- **Multi-stage build:**
  - `build` installs the API's dependencies and compiles TypeScript.
  - `deps` installs production dependencies only (`--omit=dev`).
  - `runtime` copies in those dependencies and the compiled `dist/`, and nothing else: no compiler, no tests, no source.
- **Runs as the base image's `node` user** (uid 1000). The app's files belong to root, so the process can't change them.
- **Started in exec form** (`CMD ["node", ...]`), so Node is PID 1 and receives ECS's `SIGTERM` itself. The app handles the signal (ADR 0013).
- **Allowlisted build context.** `api/Dockerfile.dockerignore` sends Docker only the manifests and `api/` sources.
- **Labelled with its commit.** `GIT_SHA` is a build argument, reported by `/api/health` and recorded as the `org.opencontainers.image.revision` label.
- **A `HEALTHCHECK` for local runs and CI.** ECS uses its own health checks instead.
- **Checked in CI.** The image is built on every PR, then must become healthy, answer `/api/health` with the commit, run as a non-root user, and exit 0 on `docker stop`.
- **No setuid or setgid binaries.** The runtime stage strips those bits, so OS-package flaws that need a privileged helper (such as `mount` or `su`) have nothing to use. Remaining scan findings in packages the app never runs, such as Perl, are accepted and reviewed when the base image updates on Mondays (thanks dependabot).

## Consequences

- A base-image update arrives as a Dependabot PR with a new digest, and CI checks it before merge.
- The build needs the root manifests and lock file, so it runs from the repository root.
- Every PR spends a minute or two building the image. Layer caching can come later if that grows.
- The image isn't pushed anywhere yet. A registry (ECR) and pushing from CI come next.
