locals {
  # At most one of these exists (see the redirect_to_primary validation).
  viewer_request_function_arn = one(concat(
    aws_cloudfront_function.basic_auth[*].arn,
    aws_cloudfront_function.redirect_to_primary[*].arn,
  ))
}

data "aws_cloudfront_cache_policy" "caching_optimized" {
  name = "Managed-CachingOptimized"
}

resource "aws_cloudfront_origin_access_control" "this" {
  name                              = var.name
  description                       = "Signed requests from ${var.name} to its content bucket."
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "this" {
  comment             = var.name
  enabled             = true
  is_ipv6_enabled     = true
  http_version        = "http2and3"
  price_class         = var.price_class
  default_root_object = "index.html"
  aliases             = var.domain_names

  origin {
    origin_id                = "content"
    domain_name              = aws_s3_bucket.this.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  default_cache_behavior {
    target_origin_id           = "content"
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = data.aws_cloudfront_cache_policy.caching_optimized.id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id

    dynamic "function_association" {
      for_each = local.viewer_request_function_arn == null ? [] : [local.viewer_request_function_arn]

      content {
        event_type   = "viewer-request"
        function_arn = function_association.value
      }
    }
  }

  dynamic "origin" {
    for_each = local.fonts_enabled ? [1] : []

    content {
      origin_id                = "fonts"
      domain_name              = one(aws_s3_bucket.fonts[*].bucket_regional_domain_name)
      origin_access_control_id = aws_cloudfront_origin_access_control.this.id
    }
  }

  dynamic "ordered_cache_behavior" {
    for_each = local.fonts_enabled ? [1] : []

    content {
      path_pattern               = "/fonts/*"
      target_origin_id           = "fonts"
      viewer_protocol_policy     = "redirect-to-https"
      allowed_methods            = ["GET", "HEAD"]
      cached_methods             = ["GET", "HEAD"]
      compress                   = false # WOFF2 is already compressed
      cache_policy_id            = data.aws_cloudfront_cache_policy.caching_optimized.id
      response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id

      dynamic "function_association" {
        for_each = local.viewer_request_function_arn == null ? [] : [local.viewer_request_function_arn]

        content {
          event_type   = "viewer-request"
          function_arn = function_association.value
        }
      }
    }
  }

  dynamic "origin" {
    for_each = local.api_enabled ? [1] : []

    content {
      origin_id   = "api"
      domain_name = var.api_load_balancer.dns_name

      vpc_origin_config {
        vpc_origin_id = aws_cloudfront_vpc_origin.api[0].id
      }
    }
  }

  # Everything reaches the API as the browser sent it, except Host, and nothing is
  # cached. HTTP is refused, not redirected: a redirected POST loses its body.
  dynamic "ordered_cache_behavior" {
    for_each = local.api_enabled ? [1] : []

    content {
      path_pattern               = "/api/*"
      target_origin_id           = "api"
      viewer_protocol_policy     = "https-only"
      allowed_methods            = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
      cached_methods             = ["GET", "HEAD"]
      compress                   = false # CloudFront compresses only what it can cache
      cache_policy_id            = data.aws_cloudfront_cache_policy.caching_disabled.id
      origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.all_viewer_except_host.id
      response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id

      dynamic "function_association" {
        for_each = local.viewer_request_function_arn == null ? [] : [local.viewer_request_function_arn]

        content {
          event_type   = "viewer-request"
          function_arn = function_association.value
        }
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.this.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2025"
  }
}
