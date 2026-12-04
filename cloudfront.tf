
# Creating S3 Bucket

resource "aws_s3_bucket" "website" {
  bucket = "${var.project_name}-static-website"

  tags = {
    Name = "Static-Website-Bucket"
  }
}

# Keeping S3 Bucket Private

resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Uploading Website HTML

resource "aws_s3_object" "index" {
  bucket = aws_s3_bucket.website.id
  key    = "index.html"

  content = <<-HTML
    <!DOCTYPE html>
    <html>
    <head>
      <title>Terraform Static Website</title>
    </head>
    <body>
      <h1>Welcome to My AWS Static Website</h1>
      <p>Deployed using Terraform, S3 and CloudFront.</p>
    </body>
    </html>
  HTML

  content_type = "text/html"

  cache_control = "public, max-age=300"
}

# Create CloudFront Origin Access Control


resource "aws_cloudfront_origin_access_control" "oac" {
  name                              = "website-oac"
  description                       = "Access control for S3 origin"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Requesting ACM Certificate
# Certificates must always be in us-east-1


resource "aws_acm_certificate" "cloudfront_cert" {
  provider = aws.us_east_1

  domain_name       = "site.${var.domain_name}"
  validation_method = "DNS"

  tags = {
    Name = "CloudFront-TLS-Certificate"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Creating DNS Validation Record


resource "aws_route53_record" "cloudfront_validation" {
  for_each = {
    for dvo in aws_acm_certificate.cloudfront_cert.domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  zone_id = aws_route53_zone.main.zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.record]
}

# Validating CloudFront Certificate


resource "aws_acm_certificate_validation" "cloudfront_cert_validation" {
  provider = aws.us_east_1

  certificate_arn = aws_acm_certificate.cloudfront_cert.arn

  validation_record_fqdns = [
    for record in aws_route53_record.cloudfront_validation :
    record.fqdn
  ]
}

# Creating CloudFront Distribution

resource "aws_cloudfront_distribution" "website_cdn" {
  enabled             = true
  default_root_object = "index.html"

  aliases = [
    "site.${var.domain_name}"
  ]

  origin {
    domain_name              = aws_s3_bucket.website.bucket_regional_domain_name
    origin_id                = "s3-website-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.oac.id
  }

  default_cache_behavior {
    target_origin_id       = "s3-website-origin"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = [
      "GET",
      "HEAD"
    ]

    cached_methods = [
      "GET",
      "HEAD"
    ]

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 300
    max_ttl     = 3600

    compress = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn = aws_acm_certificate_validation.cloudfront_cert_validation.certificate_arn
    ssl_support_method  = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name = "Static-Website-CDN"
  }
}

# Allow CloudFront to Read S3

resource "aws_s3_bucket_policy" "website_policy" {
  bucket = aws_s3_bucket.website.id

  depends_on = [
    aws_s3_bucket_public_access_block.website
  ]

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowCloudFrontAccess"
        Effect = "Allow"

        Principal = {
          Service = "cloudfront.amazonaws.com"
        }

        Action = [
          "s3:GetObject"
        ]

        Resource = "${aws_s3_bucket.website.arn}/*"

        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.website_cdn.arn
          }
        }
      }
    ]
  })
}

# Route 53 DNS Record

resource "aws_route53_record" "website_dns" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "site.${var.domain_name}"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.website_cdn.domain_name
    zone_id                = aws_cloudfront_distribution.website_cdn.hosted_zone_id
    evaluate_target_health = false
  }
}