# 0018. Reaching the API through CloudFront

- **Status:** Accepted
- **Date:** 2026-12-27

## Context

The API runs on ECS in private subnets, with no way in (ADR 0017). The storefront will call it from the browser. ADR 0016 planned an internal load balancer that CloudFront reaches through a VPC origin, so CloudFront is the only way in.

## Decision

- **The API is served from the site's own domain, under `/api/*`.** The site's CloudFront distribution sends that path to the API and everything else to S3. One domain means no CORS, first-party cookies and one certificate.
- **The load balancer is internal,** in the private subnets, from the `api-service` module. It has only private addresses, so it needs no public IPs and can't be reached from the internet.
- **CloudFront reaches it through a VPC origin.** CloudFront puts a network interface in the private subnets and connects from there.
- **Each hop only accepts the one before it:**
  - the load balancer accepts HTTP only from `CloudFront-VPCOrigins-Service-SG`, the security group CloudFront manages for its VPC origins, which means only this account's distributions. CloudFront's managed prefix list was the alternative;
  - the tasks accept the API's port only from the load balancer.
- **HTTP between CloudFront and the load balancer.** The traffic stays inside AWS, between CloudFront's interface in the VPC and the load balancer. HTTPS would need a certificate for a name the load balancer answers to. Production revisits this.
- **The `/api/*` behavior:**
  - nothing is cached;
  - all HTTP methods are allowed;
  - viewer headers, cookies and query strings are forwarded, except `Host`;
  - HTTPS only, with no redirect from HTTP, because a redirected `POST` loses its body;
  - the site's security headers apply;
  - staging's basic auth applies, and the function removes the `Authorization` header after checking it, so the staging password never reaches the API.
- **Load balancer settings:**
  - requests with malformed headers are dropped;
  - the target group checks `/api/health` every 15 seconds;
  - a stopping task gets 30 seconds to finish its requests.
- **It's built in three steps,** because each root needs something the other creates:
  1. the API root: the load balancer;
  2. the site root: the VPC origin and the `/api/*` behavior;
  3. the API root again: the load balancer's rule for CloudFront's security group.

## Consequences

- The load balancer costs about $16.50 a month, plus a small charge for the traffic it handles.
- The site root finds the load balancer by name, and the API root finds CloudFront's security group by name. Each root depends on the other existing.
- Security Hub will flag the load balancer's HTTP listener (control ELB.1, redirect HTTP to HTTPS). That's expected.
- VPC origins don't support Lambda@Edge origin triggers or gRPC. Neither is used.
- Stripe's webhooks will need a way past staging's basic auth. That's decided with checkout.
