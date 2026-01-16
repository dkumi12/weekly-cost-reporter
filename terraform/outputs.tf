output "s3_bucket_name" {
  description = "S3 bucket name for cost dashboard"
  value       = aws_s3_bucket.cost_dashboard.id
}

output "s3_website_url" {
  description = "S3 website endpoint for cost dashboard"
  value       = "http://${aws_s3_bucket.cost_dashboard.bucket}.s3-website-${var.aws_region}.amazonaws.com"
}

output "lambda_function_name" {
  description = "Lambda function name"
  value       = aws_lambda_function.cost_reporter.function_name
}

output "lambda_function_arn" {
  description = "Lambda function ARN"
  value       = aws_lambda_function.cost_reporter.arn
}

output "sns_topic_arn" {
  description = "SNS topic ARN for cost alerts"
  value       = aws_sns_topic.cost_alerts.arn
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for Lambda"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "report_json_url" {
  description = "Direct URL to cost report JSON"
  value       = "https://${aws_s3_bucket.cost_dashboard.bucket}.s3.${var.aws_region}.amazonaws.com/report.json"
}
