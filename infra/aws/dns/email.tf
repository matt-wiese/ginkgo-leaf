locals {
  # Stable records cache for an hour. _dmarc stays at 300 while its policy may still change.
  stable_ttl = 3600
}

# --- TXT records at the apex (ginkgo-leaf.com) ---------------------------------
# Route 53 keeps ONE record set per name and type, so every TXT value for the
# apex lives in this single resource.
resource "aws_route53_record" "apex_txt" {
  zone_id = aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "TXT"
  ttl     = local.stable_ttl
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
  ttl     = local.stable_ttl
  records = ["1 smtp.google.com"] # priority, then mail server
}

# --- DKIM: the public key for Google's signature on our mail -------------------
# One DNS string holds at most 255 characters and a 2048-bit key is longer, so
# regexall cuts it into 255-character chunks and join() puts \"\" between them.
# Route 53 stores those as separate strings in ONE value; receivers rejoin them.
resource "aws_route53_record" "google_dkim" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "google._domainkey.${var.domain_name}"
  type    = "TXT"
  ttl     = local.stable_ttl
  records = [join("\"\"", regexall(".{1,255}", var.google_dkim_public_key))]
}

# --- DMARC: policy for mail that fails, and where to send reports ---------------
# Tightened over time by changing var.dmarc_policy: none → quarantine → reject.
resource "aws_route53_record" "dmarc" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "_dmarc.${var.domain_name}"
  type    = "TXT"
  ttl     = 300
  records = ["v=DMARC1; p=${var.dmarc_policy}; rua=mailto:dmarc@${var.domain_name}"]
}
