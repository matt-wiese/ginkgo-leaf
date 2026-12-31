# 0017. Running the API on ECS Fargate

- **Status:** Accepted. Amended by ADR 0019 (what decides the running image).
- **Date:** 2026-12-23

## Context

The API's image is built for arm64 and pushed to ECR (ADRs 0014 and 0015). Each environment has a network with private subnets and outbound HTTPS through a NAT instance (ADR 0016). Something has to run the image there, keep it running, and replace it safely when a new image arrives.

## Decision

- **ECS on Fargate, from the `api-service` module,** in each environment's API root. The module has the cluster, the task definition, the service, the two roles, the log group and the security group.
- **One task with a quarter vCPU and 512 MiB, on Graviton (ARM64).** Staging runs on Fargate Spot. Production decides when it's built.
- **The task is locked down:**
  - it runs in the private subnets with no public IP;
  - its root filesystem is read-only and all Linux capabilities are dropped, the same as the smoke test;
  - it runs as the image's `node` user;
  - its security group allows HTTPS out and nothing in. The load balancer's security group will get the only inbound rule.
- **Two roles:**
  - the execution role lets ECS pull from this repository and write to this log group, and nothing else;
  - the task role is the API's own. It has no permissions yet, and it trusts ECS only for tasks in this account and Region.
- **Logs go to CloudWatch Logs,** kept 30 days, in non-blocking mode.
- **ECS runs the health check on `/api/health`,** because it ignores the image's `HEALTHCHECK`.
- **Deployments are rolling:** a new task starts and must be healthy before the old one stops. The circuit breaker rolls back a deployment whose tasks keep failing. Terraform waits for each deployment to finish.
- **Which image runs is `image_tag` in the root's `terraform.tfvars`:** a commit SHA, changed by PR, until the deploy pipeline takes over.
- **The root manages ECS's service-linked role,** so it exists before the first service starts.

## Consequences

- On Spot, AWS can stop the task with two minutes' warning. ECS then starts a replacement, and staging can be down briefly.
- The API root depends on the network root: it finds the VPC and the private subnets by their tags.
- Until the deploy pipeline exists, a new API image runs only after a PR changes `image_tag` and the root is applied.
- Container Insights is off. Whether its extra metrics are worth paying for is decided with monitoring, in March.
- Nothing outside the VPC can reach the API yet. That comes with the load balancer.
