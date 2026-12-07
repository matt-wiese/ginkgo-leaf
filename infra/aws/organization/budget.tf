# The management account pays for the whole organization, so a budget here
# with no filters covers management, staging and production.
locals {
  budget_alerts = [
    { threshold = 50, type = "ACTUAL" },     # early heads-up
    { threshold = 80, type = "FORECASTED" }, # on track to overspend
    { threshold = 100, type = "ACTUAL" },    # over budget
  ]
}

resource "aws_budgets_budget" "monthly" {
  name         = "ginkgo-leaf-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = local.budget_alerts

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value.threshold
      threshold_type             = "PERCENTAGE"
      notification_type          = notification.value.type
      subscriber_email_addresses = [var.owner_email]
    }
  }
}
