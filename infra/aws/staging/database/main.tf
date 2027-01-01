# Staging's PostgreSQL database (ADR 0020). It has its own state, apart from the API's,
# so a plan that changes the API can never touch the data.

# Staging's network, from infra/aws/staging/network, found by its tags.
data "aws_vpc" "staging" {
  tags = {
    Name = "ginkgo-leaf-staging"
  }
}

data "aws_subnets" "isolated" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.staging.id]
  }

  tags = {
    Tier = "isolated"
  }
}

# The API's tasks, from infra/aws/staging/api: the only thing that may connect.
data "aws_security_group" "api_tasks" {
  name   = "ginkgo-leaf-staging-api-tasks"
  vpc_id = data.aws_vpc.staging.id
}

# RDS's own role in this account. Created first, for the same reason as ECS's: the first
# database can fail while a brand-new role is still spreading through IAM.
resource "aws_iam_service_linked_role" "rds" {
  aws_service_name = "rds.amazonaws.com"
}

module "database" {
  source = "../../../modules/postgres"

  name                     = "ginkgo-leaf-staging"
  vpc_id                   = data.aws_vpc.staging.id
  subnet_ids               = data.aws_subnets.isolated.ids
  client_security_group_id = data.aws_security_group.api_tasks.id
  database_name            = "ginkgo_leaf"
  apply_immediately        = true # Nobody depends on staging's uptime.

  depends_on = [aws_iam_service_linked_role.rds]
}
