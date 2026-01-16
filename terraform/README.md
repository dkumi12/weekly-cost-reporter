# Terraform Configuration for Weekly Cost Reporter

## Quick Start

```bash
cd terraform

# Initialize Terraform
terraform init

# Review the plan
terraform plan -var="email_subscription=your-email@example.com"

# Deploy
terraform apply -var="email_subscription=your-email@example.com"
```

## Variables

Create a `terraform.tfvars` file:

```hcl
aws_region         = "us-east-1"
environment        = "prod"
project_name       = "cloud-cost-reporter"
alert_threshold    = 50.0
currency          = "USD"
schedule_expression = "rate(7 days)"
email_subscription = "your-email@example.com"
```

## Resources Created

- **S3 Bucket**: Public website hosting for dashboard + report.json
- **Lambda Function**: Cost analysis and report generation
- **SNS Topic**: Email alerts when costs exceed threshold
- **EventBridge Rule**: Weekly scheduler for Lambda
- **IAM Role & Policies**: Lambda execution permissions
- **CloudWatch Log Group**: Lambda logs (7-day retention)

## Manual Test

```bash
# Invoke Lambda manually
aws lambda invoke \
  --function-name Weekly-Cost-Reporter \
  --region us-east-1 \
  output.json

# Check the report
aws s3 cp s3://cloud-cost-reporter-ACCOUNT_ID/report.json -
```

## Cleanup

```bash
terraform destroy -var="email_subscription=your-email@example.com"
```
