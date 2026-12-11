output "role_arn" {
  description = "ARN of the Config recorder role."
  value       = aws_iam_role.this.arn
}

output "recorder_name" {
  description = "Name of the configuration recorder."
  value       = aws_config_configuration_recorder.this.name
}

output "delivery_channel_name" {
  description = "Name of the delivery channel."
  value       = aws_config_delivery_channel.this.name
}
