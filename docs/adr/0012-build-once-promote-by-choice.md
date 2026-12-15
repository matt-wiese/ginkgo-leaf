# 0012. Build once, promote releases by choice

- **Status:** Accepted
- **Date:** 2026-12-14

## Context

ADR 0011 sent every change on `main` to staging and then, after approval, to production. Two things changed. The storefront (`web/`) is now a build rather than a folder of finished files, and it will carry placeholder artwork until February, so production has to keep the coming-soon page until launch. And with a production job on every merge, an approval that wasn't given straight away held up the production queue.

## Decision

- Every push to `main` that changes the storefront builds it once (`deploy.yml`) and keeps that build as a run artifact for 30 days. Staging gets the build automatically.
- Production gets a build only through `promote.yml`, which is run by hand. Given a Deploy run ID, or by default the latest successful one from `main`, it:
  - checks the run is a Deploy run of `main` that succeeded, which means its staging deploy and smoke test passed;
  - refuses a build that still contains placeholder artwork (`data-placeholder`);
  - waits for approval, then deploys that exact build to production.
- Hashed files under `assets/` are uploaded first with `Cache-Control: public, max-age=31536000, immutable` and are never deleted by a deploy, so a page that's cached somewhere keeps finding its files. Everything else is revalidated on every visit (`max-age=0, s-maxage=86400`), as in ADR 0011.
- Release builds don't use a dependency cache. `npm ci` installs from the registry and checks every package against the hashes in `package-lock.json`.
- `site/`, the coming-soon page, is no longer deployed. Production keeps it until the first promotion.

## Consequences

- Production runs exactly what passed on staging, file for file, not a rebuild of the same commit.
- Merges no longer queue production approvals. A release is a deliberate act with a record: each promote run names the Deploy run and commit it shipped.
- Until the placeholders are gone, every promotion stops at the check. That's the guard working, and it exercises the promotion path before launch.
- A build older than 30 days can't be promoted. Run a fresh deploy first.
- Old hashed files build up in the bucket, a few hundred KB per release. Pruning them can come later.
- Amends ADR 0011, which still covers the OIDC roles, environments and approval gate.
