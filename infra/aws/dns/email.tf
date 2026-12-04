# --- TXT records at the apex (ginkgo-leaf.com) ---------------------------------
# Route 53 keeps ONE record set per name and type, so every TXT value for the
# apex lives in this single resource.
resource "aws_route53_record" "apex_txt" {
  zone_id = aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "TXT"
  ttl     = 300 # short while setting up email; raised once it all works
  records = ["google-site-verification=${var.google_site_verification}"]
}
