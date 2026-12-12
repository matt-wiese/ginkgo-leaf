# Licensed fonts (e.g. ITF FFL) may be self-hosted for our own site but not redistributed.
locals {
  fonts_enabled = var.fonts_bucket_name != null
}

resource "aws_s3_bucket" "fonts" {
  count  = local.fonts_enabled ? 1 : 0
  bucket = var.fonts_bucket_name
}

resource "aws_s3_bucket_public_access_block" "fonts" {
  count                   = local.fonts_enabled ? 1 : 0
  bucket                  = aws_s3_bucket.fonts[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "fonts" {
  count  = local.fonts_enabled ? 1 : 0
  bucket = aws_s3_bucket.fonts[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "fonts" {
  count  = local.fonts_enabled ? 1 : 0
  bucket = aws_s3_bucket.fonts[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    blocked_encryption_types = ["SSE-C"]
  }
}

# These files aren't in Git, so the bucket keeps its own history.
resource "aws_s3_bucket_versioning" "fonts" {
  count  = local.fonts_enabled ? 1 : 0
  bucket = aws_s3_bucket.fonts[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_policy" "fonts" {
  count  = local.fonts_enabled ? 1 : 0
  bucket = aws_s3_bucket.fonts[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Only the fonts/ prefix; the license kept beside them stays private.
        Sid       = "AllowThisDistributionToReadFonts"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.fonts[0].arn}/fonts/*"
        Condition = { StringEquals = { "AWS:SourceArn" = aws_cloudfront_distribution.this.arn } }
      },
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = [aws_s3_bucket.fonts[0].arn, "${aws_s3_bucket.fonts[0].arn}/*"]
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      },
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.fonts]
}
