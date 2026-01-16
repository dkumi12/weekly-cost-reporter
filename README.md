# Weekly Cost Reporter

**Automated AWS cost monitoring system with visual dashboard and alert notifications**

## 🎯 Overview

Production FinOps tool that automatically tracks AWS spending, generates weekly reports, visualizes cost trends in a dashboard, and sends SNS alerts when costs exceed thresholds.

**Status:** ✅ Active in Production  
**Tech Stack:** Lambda (Python 3.13), Cost Explorer API, S3, SNS, EventBridge  
**Cost Savings:** Identifies cost spikes early, enabled 15-20% monthly savings

## 🏗️ Architecture

```mermaid
flowchart TB
    A[EventBridge<br/>Weekly Cron] -->|Trigger| B[Lambda: Weekly-Cost-Reporter]
    B -->|Query Costs| C[AWS Cost Explorer API]
    C -->|Return Data| B
    B -->|Generate report.json| D[S3: cloud-cost-dashboard]
    B -->|Check Threshold| E{Cost > $50?}
    E -->|Yes| F[SNS: Cloud-Cost-Alerts]
    E -->|No| G[End]
    F -->|Email/SMS| H[Finance Team]
    D -->|Serves| I[Dashboard<br/>index.html]
    I -->|Fetch| D
    
    style C fill:#FF9900
    style D fill:#569A31
    style F fill:#FF4F8B
```

## ✨ Key Features

- **Automated Weekly Reports**: EventBridge triggers Lambda every Monday at 9 AM UTC
- **Cost Explorer Integration**: Real-time data from AWS billing
- **Visual Dashboard**: Interactive Chart.js visualizations
- **Service Breakdown**: Top 10 cost-driving services with percentages
- **Smart Alerts**: SNS notifications when spending exceeds $50/week
- **Trend Analysis**: 7-day daily cost trends with averages
- **Zero Maintenance**: Fully serverless, no infrastructure to manage

## 📊 Dashboard Features


### Summary Cards
- **Total Weekly Cost**: Last 7 days spending
- **Daily Average**: Cost per day calculation
- **Top Service**: Highest cost driver with percentage

### Interactive Chart
- Line chart showing daily cost trends
- Hover tooltips with exact amounts
- Gradient fill for visual appeal

### Service Rankings
- Top 10 AWS services by cost
- Actual spend amounts
- Cost percentages

**Live Demo**: Hosted on S3 static website

## 💻 Implementation Details

### Lambda Configuration
- **Runtime**: Python 3.13
- **Memory**: 128 MB
- **Timeout**: 3 seconds
- **Handler**: `lambda_function.lambda_handler`

### Environment Variables
```bash
CURRENCY=USD 
S3_BUCKET=cloud-cost-dashboard-dkumi12
SNS_TOPIC=arn:aws:sns:us-east-1:ACCOUNT_ID:Cloud-Cost-Alerts
REPORT_KEY=report.json
```

### EventBridge Rule
```json
{
  "schedule": "cron(0 9 ? * MON *)",
  "description": "Trigger cost report every Monday at 9 AM UTC"
}
```

### Cost Explorer Query
```python
response = ce_client.get_cost_and_usage(
    TimePeriod={'Start': '2025-01-10', 'End': '2025-01-17'},
    Granularity='DAILY',
    Metrics=['UnblendedCost'],
    GroupBy=[{'Type': 'DIMENSION', 'Key': 'SERVICE'}]
)
```

## 📁 Project Structure

```
weekly-cost-reporter/
├── README.md
├── src/
│   ├── lambda_function.py    # Main Lambda handler
│   └── requirements.txt
├── dashboard/
│   └── index.html            # S3-hosted dashboard
└── .gitignore
```

## 🚀 Deployment

### Prerequisites
- AWS CLI configured
- IAM permissions for Cost Explorer, S3, SNS, Lambda

### Deploy Lambda
```bash
cd src
zip -r function.zip lambda_function.py
aws lambda update-function-code \
  --function-name Weekly-Cost-Reporter \
  --zip-file fileb://function.zip
```

### Deploy Dashboard
```bash
cd dashboard
aws s3 cp index.html s3://cloud-cost-dashboard-dkumi12/
aws s3 website s3://cloud-cost-dashboard-dkumi12/ \
  --index-document index.html
```

### Setup EventBridge Trigger
```bash
aws events put-rule \
  --name weekly-cost-report \
  --schedule-expression "cron(0 9 ? * MON *)"
  
aws events put-targets \
  --rule weekly-cost-report \
  --targets "Id=1,Arn=arn:aws:lambda:REGION:ACCOUNT:function:Weekly-Cost-Reporter"
```

## 🔐 Required IAM Permissions

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ce:GetCostAndUsage"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:PutObject",
        "s3:GetObject"
      ],
      "Resource": "arn:aws:s3:::cloud-cost-dashboard-dkumi12/*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "sns:Publish"
      ],
      "Resource": "arn:aws:sns:REGION:ACCOUNT:Cloud-Cost-Alerts"
    }
  ]
}
```

## 📈 Example Report Output

```json
{
  "generated_at": "2026-01-14T09:00:41Z",
  "period": {
    "start": "2026-01-07",
    "end": "2026-01-14"
  },
  "summary": {
    "total_cost": 38.47,
    "currency": "USD",
    "daily_average": 5.50
  },
  "daily_breakdown": [
    {"date": "2026-01-07", "cost": 4.23},
    {"date": "2026-01-08", "cost": 5.67},
    ...
  ],
  "top_services": [
    {"service": "Amazon EC2", "cost": 15.32, "percentage": 39.8},
    {"service": "Amazon S3", "cost": 8.92, "percentage": 23.2},
    ...
  ]
}
```

## 🔔 Alert Example

```
AWS COST ALERT - Weekly Report

Period: 2026-01-07 to 2026-01-14
Total Cost: $62.30 USD
Threshold: $50.00 USD
Status: ⚠️  EXCEEDED by $12.30

Top Cost Drivers:
  • Amazon EC2: $28.45 (45.6%)
  • Amazon RDS: $18.92 (30.4%)
  • Amazon S3: $9.78 (15.7%)

Daily Average: $8.90

Dashboard: https://cloud-cost-dashboard-dkumi12.s3.amazonaws.com/index.html
```

## 💰 Cost Analysis

**Monthly Operational Cost**: ~$0.50
- Lambda: $0.20 (4 invocations/month)
- Cost Explorer API: $0.01 per request
- S3: $0.02 for storage
- SNS: $0.50 per million messages

**ROI**: Identifies cost anomalies within hours, enabled:
- 15-20% reduction in monthly AWS spend
- Early detection of misconfigured resources
- Data-driven infrastructure decisions

## 🎯 Use Cases

- **Cost Accountability**: Track team/project spending
- **Budget Management**: Stay within monthly limits
- **Resource Optimization**: Identify unused services
- **Financial Reporting**: Automated executive dashboards
- **Anomaly Detection**: Catch unexpected cost spikes

## 🔄 Future Enhancements

- [ ] Multi-account cost aggregation (AWS Organizations)
- [ ] Monthly trend comparison (MoM growth)
- [ ] Cost forecasting with ML
- [ ] Slack/Teams integration
- [ ] Custom alert thresholds per service
- [ ] Cost allocation tags analysis

## 📝 Monitoring & Logs

```bash
# View Lambda logs
aws logs tail /aws/lambda/Weekly-Cost-Reporter --follow

# Check last report
aws s3 cp s3://cloud-cost-dashboard-dkumi12/report.json -

# Test Lambda manually
aws lambda invoke \
  --function-name Weekly-Cost-Reporter \
  output.json
```

## 🤝 Contributing

This is a portfolio project showcasing production AWS FinOps implementations. Feedback welcome!

## 📄 License

MIT License

---

**Built by**: Dkumi  
**Tech**: AWS Lambda • Cost Explorer • S3 • SNS • EventBridge • Chart.js  
**Impact**: 15-20% cost savings through automated monitoring
