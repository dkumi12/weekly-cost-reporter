# ==============================================================================
# LAMBDA FUNCTION FOR COST REPORTING
# ==============================================================================

# Package Lambda function
data "archive_file" "lambda_package" {
  type        = "zip"
  source_dir  = "../src"
  output_path = "${path.module}/lambda_package.zip"
}

resource "aws_lambda_function" "cost_reporter" {
  filename         = data.archive_file.lambda_package.output_path
  function_name    = "Weekly-Cost-Reporter"
  role            = aws_iam_role.lambda_execution.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = "python3.13"
  timeout         = 60
  memory_size     = 128
  source_code_hash = data.archive_file.lambda_package.output_base64sha256

  environment {
    variables = {
      CURRENCY     = var.currency
      S3_BUCKET    = aws_s3_bucket.cost_dashboard.id
      SNS_TOPIC    = aws_sns_topic.cost_alerts.arn
      REPORT_KEY   = "report.json"
    }
  }
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${aws_lambda_function.cost_reporter.function_name}"
  retention_in_days = 7
}

# ==============================================================================
# IAM ROLE & POLICIES
# ==============================================================================

resource "aws_iam_role" "lambda_execution" {
  name = "${var.project_name}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.project_name}-lambda-policy"
  role = aws_iam_role.lambda_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "ce:GetCostAndUsage",
          "ce:GetCostForecast"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl"
        ]
        Resource = "${aws_s3_bucket.cost_dashboard.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.cost_alerts.arn
      }
    ]
  })
}

# ==============================================================================
# EVENTBRIDGE SCHEDULE (Weekly Trigger)
# ==============================================================================

resource "aws_cloudwatch_event_rule" "weekly_schedule" {
  name                = "${var.project_name}-schedule"
  description         = "Trigger cost reporter weekly"
  schedule_expression = var.schedule_expression
}

resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.weekly_schedule.name
  target_id = "WeeklyCostReporter"
  arn       = aws_lambda_function.cost_reporter.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.cost_reporter.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.weekly_schedule.arn
}

# ==============================================================================
# DATA SOURCES
# ==============================================================================

data "aws_caller_identity" "current" {}
