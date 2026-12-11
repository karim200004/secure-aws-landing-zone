###############################################################################
# Part 4b - Monitoring and alerting
#
# Creates:
#   - SNS alert topic in Security Tooling, with optional email subscription
#   - EventBridge rule for HIGH/CRITICAL Security Hub findings
#   - CloudWatch metric filters and alarms in the management account
#
# The alarms evaluate the CloudWatch Logs copy of the organization trail.
# 20-logging creates that log group and connects it to the trail.
###############################################################################

# ---------------------------------------------------------------------------
# Alert topic (Security Tooling)
# ---------------------------------------------------------------------------
resource "aws_sns_topic" "alerts" {
  provider = aws.security_tooling

  name = "lz-security-alerts"

  tags = merge(local.common_tags, {
    Name = "lz-security-alerts"
  })
}

data "aws_iam_policy_document" "alerts_topic" {
  statement {
    sid    = "AllowSecurityToolingAdmin"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${var.account_ids.security_tooling}:root"]
    }

    actions = [
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:AddPermission",
      "sns:RemovePermission",
      "sns:DeleteTopic",
      "sns:Subscribe",
      "sns:ListSubscriptionsByTopic",
      "sns:Publish",
    ]
    resources = [aws_sns_topic.alerts.arn]
  }

  # CloudWatch alarms in the management account publish cross-account.
  statement {
    sid    = "AllowManagementPublish"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${var.account_ids.management}:root"]
    }

    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.alerts.arn]
  }

  statement {
    sid    = "AllowEventBridgePublish"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }

    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.alerts.arn]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.account_ids.security_tooling]
    }
  }

  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions   = ["sns:Publish", "sns:Subscribe"]
    resources = [aws_sns_topic.alerts.arn]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_sns_topic_policy" "alerts" {
  provider = aws.security_tooling

  arn    = aws_sns_topic.alerts.arn
  policy = data.aws_iam_policy_document.alerts_topic.json
}

resource "aws_sns_topic_subscription" "email" {
  provider = aws.security_tooling
  count    = var.alarm_email != null ? 1 : 0

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

# ---------------------------------------------------------------------------
# High and critical Security Hub findings
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_event_rule" "high_severity" {
  provider = aws.security_tooling

  name        = "lz-securityhub-high-critical"
  description = "Route HIGH and CRITICAL Security Hub findings to the security alert topic."

  event_pattern = jsonencode({
    source      = ["aws.securityhub"]
    detail-type = ["Security Hub Findings - Imported"]
    detail = {
      findings = {
        Severity    = { Label = ["HIGH", "CRITICAL"] }
        RecordState = ["ACTIVE"]
        Workflow    = { Status = ["NEW", "NOTIFIED"] }
      }
    }
  })

  tags = merge(local.common_tags, {
    Name = "lz-securityhub-high-critical"
  })
}

resource "aws_cloudwatch_event_target" "high_severity" {
  provider = aws.security_tooling

  rule      = aws_cloudwatch_event_rule.high_severity.name
  target_id = "security-alerts"
  arn       = aws_sns_topic.alerts.arn
}

# ---------------------------------------------------------------------------
# CloudTrail metric filters
# ---------------------------------------------------------------------------
locals {
  metric_filters = {
    root_usage = {
      filter_name = "lz-root-usage"
      metric_name = "RootAccountUsage"
      title       = "Root account usage"
      threshold   = 1
      pattern     = "{ $.userIdentity.type = \"Root\" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != \"AwsServiceEvent\" }"
    }

    console_login_without_mfa = {
      filter_name = "lz-console-login-without-mfa"
      metric_name = "ConsoleLoginWithoutMFA"
      title       = "Console login without MFA"
      threshold   = 1
      pattern     = "{ ($.eventName = \"ConsoleLogin\") && ($.additionalEventData.MFAUsed != \"Yes\") && ($.userIdentity.type = \"IAMUser\") }"
    }

    iam_policy_changes = {
      filter_name = "lz-iam-policy-changes"
      metric_name = "IAMPolicyChanges"
      title       = "IAM policy changes"
      threshold   = 1
      pattern     = "{ ($.eventSource = \"iam.amazonaws.com\") && (($.eventName = \"PutUserPolicy\") || ($.eventName = \"PutRolePolicy\") || ($.eventName = \"PutGroupPolicy\") || ($.eventName = \"AttachUserPolicy\") || ($.eventName = \"AttachRolePolicy\") || ($.eventName = \"AttachGroupPolicy\") || ($.eventName = \"DetachUserPolicy\") || ($.eventName = \"DetachRolePolicy\") || ($.eventName = \"DetachGroupPolicy\") || ($.eventName = \"CreatePolicy\") || ($.eventName = \"DeletePolicy\") || ($.eventName = \"CreatePolicyVersion\") || ($.eventName = \"DeletePolicyVersion\") || ($.eventName = \"SetDefaultPolicyVersion\")) }"
    }

    scp_changes = {
      filter_name = "lz-scp-changes"
      metric_name = "SCPChanges"
      title       = "Service control policy changes"
      threshold   = 1
      pattern     = "{ ($.eventSource = \"organizations.amazonaws.com\") && (($.eventName = \"CreatePolicy\") || ($.eventName = \"UpdatePolicy\") || ($.eventName = \"DeletePolicy\") || ($.eventName = \"AttachPolicy\") || ($.eventName = \"DetachPolicy\") || ($.eventName = \"DisablePolicyType\")) }"
    }

    config_changes = {
      filter_name = "lz-config-changes"
      metric_name = "ConfigChanges"
      title       = "AWS Config changes"
      threshold   = 1
      pattern     = "{ ($.eventSource = \"config.amazonaws.com\") && (($.eventName = \"StopConfigurationRecorder\") || ($.eventName = \"DeleteConfigurationRecorder\") || ($.eventName = \"DeleteDeliveryChannel\") || ($.eventName = \"PutDeliveryChannel\") || ($.eventName = \"PutConfigurationRecorder\")) }"
    }

    unauthorized_api_calls = {
      filter_name = "lz-unauthorized-api-calls"
      metric_name = "UnauthorizedAPICalls"
      title       = "Unauthorized API calls"
      threshold   = 5
      pattern     = "{ ($.errorCode = \"*UnauthorizedOperation\") || ($.errorCode = \"AccessDenied*\") }"
    }
  }
}

resource "aws_cloudwatch_log_metric_filter" "this" {
  for_each = local.metric_filters

  name           = each.value.filter_name
  log_group_name = var.cloudtrail_log_group_name
  pattern        = each.value.pattern

  metric_transformation {
    name      = each.value.metric_name
    namespace = "LZ/CloudTrail"
    value     = "1"
  }
}

# ---------------------------------------------------------------------------
# Alarms
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = local.metric_filters

  alarm_name          = "lz-${replace(each.key, "_", "-")}"
  alarm_description   = each.value.title
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = each.value.metric_name
  namespace           = "LZ/CloudTrail"
  period              = 300
  statistic           = "Sum"
  threshold           = each.value.threshold
  treat_missing_data  = "notBreaching"

  alarm_actions = [aws_sns_topic.alerts.arn]

  tags = merge(local.common_tags, {
    Name = "lz-${replace(each.key, "_", "-")}"
  })
}
