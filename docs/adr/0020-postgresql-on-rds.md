# 0020. PostgreSQL on RDS

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

Orders, products and engraving text go in PostgreSQL on RDS (ADR 0003). The network already has an isolated tier for it, with no route out of the VPC (ADR 0016). This records how the database is set up, starting with staging.

## Decision

- **One RDS instance per environment, from the `postgres` module,** in a root of its own (`infra/aws/<environment>/database`). Its state is separate from the API's, so a change to the API can't touch the data.
- **PostgreSQL 18,** the newest major version on RDS, with standard support until February 2031. RDS installs minor versions by itself.
- **Staging runs the smallest size,** a db.t4g.micro in one zone with 20 GiB of gp3 storage. It can grow to 50 GiB. Production decides its size, and whether it needs a standby in a second zone, when it's built.
- **Only the API's tasks can connect:**
  - the instance is in the isolated subnets and has no public address;
  - its security group allows port 5432 from the tasks' security group, and nothing out;
  - RDS refuses connections without TLS.
- **RDS manages the admin password.** It creates it, keeps it in Secrets Manager and changes it every seven days. It's never in Terraform's state, in Git or on a laptop.
- **The API won't use the admin user.** It gets its own, with only the permissions it needs, when it connects in February.
- **Storage and backups are encrypted.** Staging keeps backups for 7 days and can be restored to any second in that time.
- **Deletion protection is on,** and deleting the database leaves a final snapshot.
- **Statements slower than a second are logged without their parameters,** so customers' details stay out of the logs as long as the API passes values as parameters and never writes them into the SQL text. Logs go to CloudWatch for 30 days.

## Consequences

- Staging's database costs about $14.50 a month: about $12 for the instance, $2.30 for storage and $0.40 for the secret.
- With one instance in one zone, a failure or a restart means a few minutes without the database. That's fine for staging.
- Nobody can connect from a laptop. Admin access is through CloudShell inside the VPC, using the tasks' security group.
- Anything running with the tasks' security group can reach the database's port, but still needs a user and password.
- A backup that's never been restored isn't proven. The restore drill is in March.
- The database root finds the tasks' security group by name, so the API root has to exist first. To remove the API root, remove this one before it.
