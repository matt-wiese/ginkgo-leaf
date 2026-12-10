# An A record (IPv4) and an AAAA record (IPv6) for every name, all aliased to the distribution.
locals {
  alias_records = {
    for pair in setproduct(var.domain_names, ["A", "AAAA"]) :
    "${pair[0]} ${pair[1]}" => { name = pair[0], type = pair[1] }
  }
}

resource "aws_route53_record" "alias" {
  provider = aws.dns
  for_each = local.alias_records

  zone_id = var.zone_id
  name    = each.value.name
  type    = each.value.type

  alias {
    name                   = aws_cloudfront_distribution.this.domain_name
    zone_id                = aws_cloudfront_distribution.this.hosted_zone_id
    evaluate_target_health = false
  }
}
