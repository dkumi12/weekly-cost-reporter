import json
import boto3
import os
from datetime import datetime, timedelta
from decimal import Decimal

# Initialize AWS clients
ce_client = boto3.client('ce')  # Cost Explorer
s3_client = boto3.client('s3')
sns_client = boto3.client('sns')

# Environment variables
CURRENCY = os.environ['CURRENCY']
S3_BUCKET = os.environ['S3_BUCKET']
SNS_TOPIC = os.environ['SNS_TOPIC']
REPORT_KEY = os.environ['REPORT_KEY']

# Cost threshold for alerts (in USD)
ALERT_THRESHOLD = 50.0


class DecimalEncoder(json.JSONEncoder):
    """Convert Decimal to float for JSON serialization"""
    def default(self, obj):
        if isinstance(obj, Decimal):
            return float(obj)
        return super(DecimalEncoder, self).default(obj)


def lambda_handler(event, context):
    """
    Weekly AWS cost reporter that:
    1. Fetches cost data from Cost Explorer
    2. Generates JSON report
    3. Uploads to S3 for dashboard consumption
    4. Sends SNS alert if costs exceed threshold
    """
    try:
        print("Starting weekly cost report generation...")
        
        # Get date range (last 7 days)
        end_date = datetime.utcnow().date()
        start_date = end_date - timedelta(days=7)
        
        # Fetch cost data from Cost Explorer
        cost_data = get_cost_and_usage(
            start_date.isoformat(),
            end_date.isoformat()
        )
        
        # Generate report
        report = generate_report(cost_data, start_date, end_date)
        
        # Upload to S3
        upload_to_s3(report)
        
        # Check if alert needed
        total_cost = report['summary']['total_cost']
        if total_cost > ALERT_THRESHOLD:
            send_cost_alert(report)
        
        print(f"Cost report generated successfully. Total: ${total_cost:.2f}")
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Cost report generated successfully',
                'total_cost': total_cost,
                'report_location': f"s3://{S3_BUCKET}/{REPORT_KEY}"
            })
        }
        
    except Exception as e:
        print(f"Error generating cost report: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps({'error': str(e)})
        }



def get_cost_and_usage(start_date, end_date):
    """
    Fetch cost and usage data from AWS Cost Explorer
    """
    response = ce_client.get_cost_and_usage(
        TimePeriod={
            'Start': start_date,
            'End': end_date
        },
        Granularity='DAILY',
        Metrics=['UnblendedCost'],
        GroupBy=[
            {'Type': 'DIMENSION', 'Key': 'SERVICE'}
        ]
    )
    
    return response['ResultsByTime']


def generate_report(cost_data, start_date, end_date):
    """
    Generate structured cost report from raw Cost Explorer data
    """
    daily_costs = []
    service_breakdown = {}
    total_cost = 0.0
    
    for day in cost_data:
        date = day['TimePeriod']['Start']
        day_total = 0.0
        
        for group in day['Groups']:
            service = group['Keys'][0]
            cost = float(group['Metrics']['UnblendedCost']['Amount'])
            
            # Accumulate service costs
            if service not in service_breakdown:
                service_breakdown[service] = 0.0
            service_breakdown[service] += cost
            day_total += cost
        
        daily_costs.append({
            'date': date,
            'cost': round(day_total, 2)
        })
        total_cost += day_total
    
    # Sort services by cost (descending)
    top_services = sorted(
        service_breakdown.items(),
        key=lambda x: x[1],
        reverse=True
    )[:10]  # Top 10 services
    
    report = {
        'generated_at': datetime.utcnow().isoformat(),
        'period': {
            'start': start_date.isoformat(),
            'end': end_date.isoformat()
        },
        'summary': {
            'total_cost': round(total_cost, 2),
            'currency': CURRENCY.strip(),
            'daily_average': round(total_cost / 7, 2)
        },
        'daily_breakdown': daily_costs,
        'top_services': [
            {
                'service': service,
                'cost': round(cost, 2),
                'percentage': round((cost / total_cost * 100), 1)
            }
            for service, cost in top_services
        ]
    }
    
    return report


def upload_to_s3(report):
    """
    Upload cost report to S3 for dashboard consumption
    """
    s3_client.put_object(
        Bucket=S3_BUCKET,
        Key=REPORT_KEY,
        Body=json.dumps(report, cls=DecimalEncoder, indent=2),
        ContentType='application/json',
        CacheControl='no-cache'
    )
    print(f"Report uploaded to s3://{S3_BUCKET}/{REPORT_KEY}")



def send_cost_alert(report):
    """
    Send SNS notification when costs exceed threshold
    """
    total_cost = report['summary']['total_cost']
    period = report['period']
    top_services = report['top_services'][:3]  # Top 3
    
    message = f"""
AWS COST ALERT - Weekly Report

Period: {period['start']} to {period['end']}
Total Cost: ${total_cost:.2f} USD
Threshold: ${ALERT_THRESHOLD:.2f} USD
Status: ⚠️  EXCEEDED by ${(total_cost - ALERT_THRESHOLD):.2f}

Top Cost Drivers:
"""
    
    for service in top_services:
        message += f"  • {service['service']}: ${service['cost']:.2f} ({service['percentage']}%)\n"
    
    message += f"""
Daily Average: ${report['summary']['daily_average']:.2f}

Dashboard: https://{S3_BUCKET}.s3.amazonaws.com/index.html
Full Report: https://{S3_BUCKET}.s3.amazonaws.com/{REPORT_KEY}

Action Required: Review usage patterns and consider optimization.
    """
    
    sns_client.publish(
        TopicArn=SNS_TOPIC,
        Subject=f'⚠️ AWS Cost Alert: ${total_cost:.2f} (Week of {period["start"]})',
        Message=message
    )
    
    print(f"Cost alert sent via SNS. Total: ${total_cost:.2f}")
