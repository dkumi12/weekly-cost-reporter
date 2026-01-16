# ==============================================================================
# S3 BUCKET FOR COST DASHBOARD
# ==============================================================================

resource "aws_s3_bucket" "cost_dashboard" {
  bucket = "${var.project_name}-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "cost_dashboard" {
  bucket = aws_s3_bucket.cost_dashboard.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_website_configuration" "cost_dashboard" {
  bucket = aws_s3_bucket.cost_dashboard.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

resource "aws_s3_bucket_policy" "cost_dashboard_public" {
  bucket = aws_s3_bucket.cost_dashboard.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.cost_dashboard.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.cost_dashboard]
}

# Upload dashboard files
resource "aws_s3_object" "dashboard_html" {
  bucket       = aws_s3_bucket.cost_dashboard.id
  key          = "index.html"
  source       = "../dashboard/index.html"
  content_type = "text/html"
  etag         = filemd5("../dashboard/index.html")
}

# ==============================================================================
# SNS TOPIC FOR COST ALERTS
# ==============================================================================

resource "aws_sns_topic" "cost_alerts" {
  name = "${var.project_name}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.email_subscription != "" ? 1 : 0
  topic_arn = aws_sns_topic.cost_alerts.arn
  protocol  = "email"
  endpoint  = var.email_subscription
}
