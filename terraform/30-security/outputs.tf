output "config_recorder_role_arns" {
  description = "Config recorder role ARN in each account."
  value = {
    management       = module.config_management.role_arn
    log_archive      = module.config_log_archive.role_arn
    security_tooling = module.config_security_tooling.role_arn
    shared_services  = module.config_shared_services.role_arn
    production       = module.config_production.role_arn
    development      = module.config_development.role_arn
    sandbox          = module.config_sandbox.role_arn
  }
}

output "config_aggregator_name" {
  description = "Name of the organization Config aggregator."
  value       = aws_config_configuration_aggregator.organization.name
}

output "config_aggregator_arn" {
  description = "ARN of the organization Config aggregator."
  value       = aws_config_configuration_aggregator.organization.arn
}

output "config_rule_names" {
  description = "Organization Config rules created in this stack."
  value       = { for key, rule in aws_config_organization_managed_rule.this : key => rule.name }
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID in Security Tooling."
  value       = aws_guardduty_detector.security_tooling.id
}

output "securityhub_fsbp_arn" {
  description = "ARN of the FSBP standards subscription."
  value       = aws_securityhub_standards_subscription.fsbp.arn
}

output "security_hub_arn" {
  description = "ARN of the Security Hub account in Security Tooling."
  value       = aws_securityhub_account.security_tooling.arn
}

output "access_analyzer_arn" {
  description = "ARN of the organization IAM Access Analyzer."
  value       = aws_accessanalyzer_analyzer.organization.arn
}

output "alert_topic_arn" {
  description = "SNS topic that receives security alarms and high-severity findings."
  value       = aws_sns_topic.alerts.arn
}

output "alarm_names" {
  description = "CloudWatch alarms created in the management account."
  value       = [for alarm in aws_cloudwatch_metric_alarm.this : alarm.alarm_name]
}
