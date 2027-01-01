terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}


# 1. SNS TOPIC + EMAIL SUBSCRIPTION

resource "aws_sns_topic" "sec_hub_alerts" {
  name = var.sns_topic_name
}

resource "aws_sns_topic_subscription" "email_alert" {
  topic_arn = aws_sns_topic.sec_hub_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Allow the account (IAM roles like our Lambda) to publish to this topic
resource "aws_sns_topic_policy" "allow_account_publish" {
  arn = aws_sns_topic.sec_hub_alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowAccountPublish"
        Effect    = "Allow"
        Principal = { AWS = data.aws_caller_identity.current.account_id }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.sec_hub_alerts.arn
      }
    ]
  })
}


# 2. EVENTBRIDGE RULE (SECURITY HUB HIGH/CRITICAL)


resource "aws_cloudwatch_event_rule" "sec_hub_high_critical" {
  name        = "sec-hub-high-critical-alerts"
  description = "Capture HIGH and CRITICAL Security Hub findings in NEW status"

  event_pattern = jsonencode({
    source      = ["aws.securityhub"]
    detail-type = ["Security Hub Findings - Imported"]
    detail = {
      findings = {
        Severity = {
          Label = ["HIGH", "CRITICAL"]
        }
        Workflow = {
          Status = ["NEW"]
        }
      }
    }
  })
}


# 3. LAMBDA PACKAGING + IAM ROLE

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda.py"
  output_path = "${path.module}/lambda.zip"
}

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "${var.lambda_function_name}-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.lambda_function_name}-policy"
  role = aws_iam_role.lambda_role.id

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
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = aws_sns_topic.sec_hub_alerts.arn
      }
    ]
  })
}

resource "aws_lambda_function" "alert_formatter" {
  function_name    = var.lambda_function_name
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  timeout = 123
  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.sec_hub_alerts.arn
    }
  }
}


# 4. WIRE EVENTBRIDGE -> LAMBDA

resource "aws_cloudwatch_event_target" "send_to_lambda" {
  rule      = aws_cloudwatch_event_rule.sec_hub_high_critical.name
  target_id = "SendToLambda"
  arn       = aws_lambda_function.alert_formatter.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.alert_formatter.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.sec_hub_high_critical.arn
}