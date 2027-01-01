# Ginkgo Leaf

Handmade wooden pet urns from Edmonds, Washington, and the production stack behind the shop, built in public as a hands-on full-stack and SRE project.

[![CI](https://github.com/matt-wiese/ginkgo-leaf/actions/workflows/ci.yml/badge.svg)](https://github.com/matt-wiese/ginkgo-leaf/actions/workflows/ci.yml)

> **Status:** January 2027. The coming-soon page is live at ginkgo-leaf.com. Behind a login, staging runs the storefront (with placeholder artwork), the API and its database, and deploys the first two on every change. Nothing is for sale yet.

## What's in this repository

| Path | What it is |
|---|---|
| `infra/github/` | This repository's own settings: branch rules, environments, Actions permissions, deploy variables |
| `infra/aws/organization/` | AWS Organizations: staging and production accounts, guardrail SCPs, Identity Center access, budget and cost-anomaly alerts |
| `infra/aws/dns/` | The `ginkgo-leaf.com` zone: email records, plus scoped roles that let each environment manage only its own site records |
| `infra/aws/**/bootstrap/` | Terraform state buckets, one per account |
| `infra/aws/{staging,production}/site/` | Each environment's site: S3, CloudFront, certificate, DNS. Staging requires a login, and sends `/api/*` to the API |
| `infra/aws/staging/network/` | Staging's network: public, private and isolated subnets in two zones, with a NAT instance for outbound access |
| `infra/aws/staging/api/` | Staging's API: its image registry (ECR), the roles that push and deploy images, the ECS Fargate service and its internal load balancer |
| `infra/aws/staging/database/` | Staging's database: PostgreSQL on RDS, reachable only from the API |
| `infra/modules/` | Reusable modules: `state-bucket`, `static-site`, `github-deploy-role`, `container-repository`, `network`, `nat-instance`, `api-service`, `postgres` |
| `site/` | The coming-soon page. Live in production until launch; no longer deployed |
| `web/` | The storefront: React + TypeScript, built with Vite. Deployed to staging on every change; promoted to production by hand |
| `api/` | The API: Node + TypeScript on Fastify. Built into an image and deployed to staging on every change |
| `docs/adr/` | Architecture decision records: what was decided, and why |
| `.github/` | CI (Terraform, workflow lint, site checks; lint, tests and builds for `web/` and `api/`; API image build and smoke test), deploy the storefront and the API to staging, promote the storefront to production |

Coming next: products in the database, served by the API and shown in the storefront. Then checkout.

## Architecture (planned)

```
Customer ──▶ CloudFront ──▶ S3: React + TypeScript storefront
                 │
                 └── /api ──▶ Load balancer ──▶ ECS Fargate: Node + TypeScript API ──▶ RDS PostgreSQL
                                                    │
                                                    ├──▶ Stripe Checkout (hosted payment page)
                                                    │      └── webhook back to the API when paid
                                                    └──▶ SES (order emails)
```

- Separate AWS accounts for `staging` and `production`, managed with AWS Organizations.
- Everything is defined in Terraform and deployed by GitHub Actions, which gets short-lived AWS credentials through OIDC. No AWS keys are stored anywhere.
- Monitoring with CloudWatch: dashboards, alarms, and a scheduled canary that walks through checkout.

## How a change gets made

1. Create a branch from `main` and make the change.
2. Open a pull request. CI must pass (the `ci-passed` check).
3. Squash-merge. `main` accepts no direct pushes, force pushes or deletion.
4. Deployments to `production` wait for manual approval.

## Roadmap

- [x] **December: foundations.** GitHub, AWS accounts, Terraform state, DNS, a "coming soon" page
- [x] **January: the app.** Storefront and API skeleton; staging infrastructure
- [ ] **February: orders end to end.** Checkout, webhooks, order emails in staging; production stood up
- [ ] **March: reliability.** SLOs, alerting, canaries, runbooks, restore drills, game days
- [ ] **April: launch**

## Decisions

- [ADR 0001: Record architecture decisions](docs/adr/0001-record-architecture-decisions.md)
- [ADR 0002: Public monorepo on GitHub Free](docs/adr/0002-public-monorepo-on-github-free.md)
- [ADR 0003: Application stack](docs/adr/0003-application-stack.md)
- [ADR 0004: Rename the project to Ginkgo Leaf ](docs/adr/0004-rename-to-ginkgo-leaf.md)
- [ADR 0005: Manage GWS by Hand ](docs/adr/0005-manage-gws-by-hand.md)
- [ADR 0006: Separate AWS accounts for staging and production ](docs/adr/0006-aws-account-structure.md)
- [ADR 0007: DNS records and Terraform state across accounts](docs/adr/0007-dns-and-state-across-accounts.md)
- [ADR 0008: Licensed fonts outside Git](docs/adr/0008-licensed-fonts-outside-git.md)
- [ADR 0009: Private staging behind Basic auth](docs/adr/0009-private-staging.md)
- [ADR 0010: Centralized root access for member accounts](docs/adr/0010-centralized-root-access.md)
- [ADR 0011: Deploy pipeline with approval for production](docs/adr/0011-deploy-pipeline.md)
- [ADR 0012: Build once, promote releases by choice](docs/adr/0012-build-once-promote-by-choice.md)
- [ADR 0013: API on Fastify, TypeScript compiled for production](docs/adr/0013-api-on-fastify.md)
- [ADR 0014: The API's container image](docs/adr/0014-api-container-image.md)
- [ADR 0015: Container registry: ECR in each environment's account](docs/adr/0015-container-registry.md)
- [ADR 0016: Network and outbound access for the API](docs/adr/0016-network-and-outbound-access.md)
- [ADR 0017: Running the API on ECS Fargate](docs/adr/0017-api-on-ecs-fargate.md)
- [ADR 0018: Reaching the API through CloudFront](docs/adr/0018-api-through-cloudfront.md)
- [ADR 0019: Deploying the API from GitHub Actions](docs/adr/0019-api-deploy-pipeline.md)
- [ADR 0020: PostgreSQL on RDS](docs/adr/0020-postgresql-on-rds.md)

## Security

See [SECURITY.md](SECURITY.md) to report a vulnerability.
