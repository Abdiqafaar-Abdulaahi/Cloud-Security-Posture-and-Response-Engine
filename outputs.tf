

output "sns_topic_arn" {
  description = "SNS Topic ARN for Security Hub alerts"
  value       = aws_sns_topic.sec_hub_alerts.arn
}

output "lambda_function_name" {
  description = "Lambda alert formatter name"
  value       = aws_lambda_function.alert_formatter.function_name
}

output "eventbridge_rule_name" {
  description = "EventBridge rule watching Security Hub"
  value       = aws_cloudwatch_event_rule.sec_hub_high_critical.name
}