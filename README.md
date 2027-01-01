 # Cloud Security Posture and Response Engine

Alerting pipeline for AWS Security Hub. Routes HIGH and CRITICAL findings to email via EventBridge, Lambda, and SNS.

No auto-remediation. A Lambda that auto-terminates an EC2 or deletes a bucket policy on a false positive is how you cause a 3am outage. This just notifies you so you can look at the finding and decide what to do.

## Flow

Security Hub (HIGH/CRITICAL, NEW) -> EventBridge rule -> Lambda -> SNS -> Email

## Files

main.tf - SNS topic, subscription, EventBridge rule and target, IAM role, Lambda function
variables.tf - region, email, topic name, lambda name
outputs.tf - SNS ARN, Lambda name, EventBridge rule name
lambda.py - reads the finding, formats the message, publishes to SNS

## Deploy

terraform init
terraform plan
terraform apply

Check your email after apply and confirm the SNS subscription.

## Test

aws securityhub batch-import-findings --findings file://finding.json

Then check the Lambda logs:

aws logs tail /aws/lambda/sec-hub-alert-formatter --since 5m

You should get one email with the title, severity, resource, and timestamp.

One gotcha: aws events put-events does not work for the aws.securityhub source. AWS rejects it with NotAuthorizedForSourceException because only the Security Hub service itself can emit that source. You have to use batch-import-findings to test.

## Clean up

terraform destroy   



## Screenshots

### EventBridge Rule and Lambda Target
![EventBridge Rule](screenshots/eventbridge-rule.png)

### Security Hub Finding
![Security Hub Finding](screenshots/security-hub-finding.png)

### Lambda Logs
![Lambda Logs](screenshots/lambda-logs.png)

### Email Alert
![Email Alert](screenshots/email_alert.png)

