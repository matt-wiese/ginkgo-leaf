# --- TXT records at the apex (ginkgo-leaf.com) ---------------------------------
# Route 53 keeps ONE record set per name and type, so every TXT value for the
# apex lives in this single resource.
resource "aws_route53_record" "apex_txt" {
  zone_id = aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "TXT"
  ttl     = 300 # short while setting up email; raised once it all works
  records = [
    "google-site-verification=${var.google_site_verification}",
    # SPF: Google's servers may send mail as @ginkgo-leaf.com; anything else
    # soft-fails. A domain may have only ONE SPF value: add new senders here.
    "v=spf1 include:_spf.google.com ~all",
  ]
}

# --- MX: where mail for @ginkgo-leaf.com is delivered --------------------------
resource "aws_route53_record" "apex_mx" {
  zone_id = aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "MX"
  ttl     = 300
  records = ["1 smtp.google.com"] # priority, then mail server
}
