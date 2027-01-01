variable "aws_region" {
  description = "AWS region for the pipeline"
  type        = string
  default     = "us-east-1"
}

variable "alert_email" {
  description = "Email address subscribed to SNS alerts"
  type        = string
  default     = "you@example.com"
}

variable "sns_topic_name" {
  description = "Name of the SNS topic for Security Hub alerts"
  type        = string
  default     = "sec-hub-alerts"
}

variable "lambda_function_name" {
  description = "Name of the Lambda function that formats alerts"
  type        = string
  default     = "sec-hub-alert-formatter"
}