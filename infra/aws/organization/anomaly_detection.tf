resource "aws_ce_anomaly_monitor" "services" {
  provider = aws.us_east_1

  name              = "ginkgo-leaf-services"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}

resource "aws_ce_anomaly_subscription" "daily" {
  provider = aws.us_east_1

  name             = "ginkgo-leaf-daily"
  frequency        = "DAILY"
  monitor_arn_list = [aws_ce_anomaly_monitor.services.arn]

  subscriber {
    type    = "EMAIL"
    address = var.owner_email
  }

  # Alert when an anomaly's total impact reaches $5 (the default is $100 and 40%).
  threshold_expression {
    dimension {
      key           = "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
      match_options = ["GREATER_THAN_OR_EQUAL"]
      values        = ["5"]
    }
  }
}
