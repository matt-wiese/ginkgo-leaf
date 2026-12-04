resource "aws_route53_zone" "main" {
  name    = var.domain_name
  comment = "HostedZone created by Route53 Registrar" # copy the exact value from generated.tf

  lifecycle {
    # Recreating the zone would give it new name servers, breaking DNS and
    # email until the registration was updated.
    prevent_destroy = true
  }
}
