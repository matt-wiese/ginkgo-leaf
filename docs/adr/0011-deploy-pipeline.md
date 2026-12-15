# 0011. Deploy pipeline: staging first, production on approval

- **Status:** Accepted. Amended by ADR 0012 (how production gets its builds).
- **Date:** 2026-12-14

## Context

The site reached staging through CI but reached production by hand. Production will run only a commit that has just passed on staging, with short-lived credentials and an approval for each release.

## Decision

- Each account has a GitHub OIDC provider and a deploy role (`github-deploy-role` module). The role trusts exactly one subject: this repository, identified by its immutable owner and repository IDs, plus one GitHub environment. It may only write the site bucket and invalidate its distribution cache.
- GitHub environments hold everything that differs between environments. The variables `AWS_ROLE_ARN`, `SITE_BUCKET`, `DISTRIBUTION_ID` and `SITE_URL` are managed by `infra/github`. The secret `BASIC_AUTH` is set by hand. Both environments accept deployments only from `main`. Production requires the my approval, with no admin bypass.
- `deploy.yml` runs on pushes to `main` that change `site/` or the deploy workflows, and on manual dispatch. It runs `staging`, then `production` with `needs: staging`.
- Both jobs call one reusable workflow, `deploy-site.yml`, so the steps exist once and staging runs any change to them first.
- The reusable job declares the environment. An environment secret still has to be named by the caller (`BASIC_AUTH: ${{ secrets.BASIC_AUTH }}`), and its value resolves inside the called job's environment. Only staging passes it.
- Concurrency is per environment (`deploy-staging`, `deploy-production`), so a production approval that's still waiting doesn't block staging.
- Each deploy:
  - syncs `site/` with `--delete` and `Cache-Control: max-age=0, s-maxage=86400`;
  - invalidates `/*` and waits;
  - runs a smoke test that checks for a 401 without credentials where a login is set, then the page text, HSTS, `Cache-Control`, and that every path the page refers to is served.
- Actions are pinned to commit SHAs, and actionlint runs in CI and in pre-commit.

## Consequences

- Production only runs a commit that just passed on staging, and only after approval. A manual `aws s3 sync` to production skips both checks, so it's for **emergencies only**.
- A job waiting for approval holds `deploy-production`. Later production deploys queue behind it, and a newer one replaces any that's already queued. So approve or reject promptly, and never approve an older run after a newer one, which would roll production back.
- A run that stalled before the approval gate couldn't be re-run. Cancelling it and dispatching a fresh run from `main` worked.
- Browsers revalidate every file on each visit, which suits file names without hashes. When the React build adds hashed names, those files get long-lived `immutable` caching, and only `index.html` keeps `max-age=0`.
