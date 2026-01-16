variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, prod)"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "cloud-cost-reporter"
}

variable "alert_threshold" {
  description = "Cost threshold in USD for SNS alerts"
  type        = number
  default     = 50.0
}

variable "currency" {
  description = "Currency for cost reporting"
  type        = string
  default     = "USD"
}

variable "schedule_expression" {
  description = "CloudWatch Events schedule expression"
  type        = string
  default     = "rate(7 days)"  # Weekly
}

variable "email_subscription" {
  description = "Email address for SNS cost alerts"
  type        = string
  default     = ""  # Set via tfvars or CLI
}
