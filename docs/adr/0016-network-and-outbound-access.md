# 0016. Network and outbound access for the API

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

The API runs on ECS Fargate behind a load balancer, with RDS for data (ADR 0003). Each environment's account needs a network for it. The API's tasks must reach Stripe on the internet, as well as ECR, CloudWatch Logs and Secrets Manager, without the internet being able to reach them. The whole organization's AWS budget is $75 a month (`monthly_budget_usd`).

## Decision

- **One VPC per environment,** from the `network` module, in a root of its own (`infra/aws/<environment>/network`). Staging is 10.20.0.0/16. Production will be 10.30.0.0/16, so the two never overlap.
- **Three tiers of /24 subnets, one per zone, in two zones:**
  - public, with a route to the internet gateway;
  - private, for the load balancer and the API's tasks;
  - isolated, for RDS, with no route out of the VPC.

  No subnet hands out public IPs by default, and the VPC's default security group has no rules.
- **The load balancer will be internal.** CloudFront reaches it through a VPC origin, so CloudFront is the only way in.
- **Outbound access goes through a NAT instance,** from the `nat-instance` module. The options, per environment per month, were:
  - a NAT gateway: about $36.50, plus a charge per GB;
  - a NAT instance: about $10.50;
  - public IPs on the tasks: about $3.65 each, but the tasks would sit in public subnets;
  - interface endpoints: about $29 for the four needed, and still no way to reach Stripe.

  How it works:
  - The private route points at a network interface that Terraform owns. The interface has source/destination check off, a fixed public IP and its own security group.
  - An Auto Scaling group keeps one t4g.micro instance running with that interface.
  - The instance runs the newest Amazon Linux 2023, looked up at launch. It's replaced every 30 days, or whenever its launch template changes, so replacing it is how it gets patched.
  - It forwards and masquerades only traffic from the private subnets (nftables). Its security group allows only HTTPS, in from those subnets and out to the internet.
  - Shell access is through Session Manager: no SSH keys, no open ports.
- **A free S3 gateway endpoint** sits on the private route table, so image layers (which ECR stores in S3) don't go through the NAT.

## Consequences

- We operate the NAT instance. It needs monitoring and alarms (March).
- Security Hub will flag it as an instance with a public IP (control EC2.9). That's expected.
- While the instance is being replaced, the private subnets lose internet access for a few minutes. The interface can be attached to only one instance at a time, so the old instance must go first. This happens every 30 days at the latest.
- There's one instance, in one zone: if that zone fails, outbound access fails too. Production will decide whether to run one per zone, with a private route table per zone.
- Only HTTPS can leave the private subnets. Any other port, such as SMTP on 587, needs a new security group rule.
- Outbound traffic always comes from one fixed public IP, which a partner could allowlist.
- Moving to a NAT gateway means swapping the module. Only the target of the private route changes.
- A t4g.nano sustains a few dozen Mbit/s. That's plenty for API calls, but not for bulk transfers.
- A t4g.nano (0.5 GiB) ran out of memory installing packages at first boot, so the instance is a t4g.micro (1 GiB).
