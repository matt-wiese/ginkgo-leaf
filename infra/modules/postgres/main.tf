# A PostgreSQL database on RDS (ADR 0020): one instance in the isolated subnets, its
# security group, its settings and its logs.

resource "aws_db_subnet_group" "this" {
  name        = var.name
  description = "Isolated subnets for ${var.name}"
  subnet_ids  = var.subnet_ids
}

# ---- Network ----
# The database accepts connections only from the client security group. It has no
# outbound rules, because it never starts a connection.

resource "aws_security_group" "this" {
  name        = "${var.name}-database"
  description = "PostgreSQL: in from the API tasks only, nothing out"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-database"
  }
}

resource "aws_vpc_security_group_ingress_rule" "from_client" {
  security_group_id            = aws_security_group.this.id
  description                  = "PostgreSQL from the API tasks"
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  referenced_security_group_id = var.client_security_group_id
}

# The other half: the client's own group has to let the connection out.
resource "aws_vpc_security_group_egress_rule" "client_to_database" {
  security_group_id            = var.client_security_group_id
  description                  = "PostgreSQL to the database"
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  referenced_security_group_id = aws_security_group.this.id
}

# ---- Settings and logs ----

# AWS's default group can't be edited, and switching groups later needs a reboot, so the
# database starts with its own. RDS already refuses connections without TLS.
resource "aws_db_parameter_group" "this" {
  name        = "${var.name}-postgres${var.major_version}"
  description = "Settings for ${var.name}"
  family      = "postgres${var.major_version}"

  # Log statements that take longer than a second...
  parameter {
    name  = "log_min_duration_statement"
    value = "1000" # milliseconds
  }

  # ...but not the parameters sent with them, which will include customers' details.
  # That only works if the API passes values as parameters, never inside the SQL text.
  parameter {
    name  = "log_parameter_max_length"
    value = "0"
  }

  # A major version upgrade needs a new group before the old one can go.
  lifecycle {
    create_before_destroy = true
  }
}

# RDS would create this group itself, and keep its logs forever.
resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/rds/instance/${var.name}/postgresql"
  retention_in_days = var.log_retention_days
}

# ---- The database ----

resource "aws_db_instance" "this" {
  identifier     = var.name
  engine         = "postgres"
  engine_version = var.major_version # RDS picks the minor version and keeps it updated.
  instance_class = var.instance_class

  db_name  = var.database_name
  username = "ginkgo_admin"

  # RDS creates the password, keeps it in Secrets Manager and changes it every seven
  # days. Terraform never sees it, so it's never in the state file.
  manage_master_user_password = true

  storage_type          = "gp3"
  allocated_storage     = 20 # GiB, the minimum for gp3
  max_allocated_storage = var.max_storage_gib
  storage_encrypted     = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  parameter_group_name            = aws_db_parameter_group.this.name
  enabled_cloudwatch_logs_exports = ["postgresql"]

  # Daily snapshots plus transaction logs: restore to any second in this period. Both
  # windows are in UTC, and start at 2 AM and 3 AM Pacific in winter.
  backup_retention_period    = var.backup_retention_days
  backup_window              = "10:00-10:30"
  maintenance_window         = "sun:11:00-sun:11:30"
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true

  # Deleting it takes two deliberate steps (turn protection off, then destroy), and
  # still leaves a final snapshot.
  deletion_protection       = true
  skip_final_snapshot       = false
  final_snapshot_identifier = "${var.name}-final"

  # Without this, some changes silently wait for the maintenance window.
  apply_immediately = var.apply_immediately

  depends_on = [aws_cloudwatch_log_group.this]
}
