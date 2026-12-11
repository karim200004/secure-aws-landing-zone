output "log_archive_bucket_name" {
  description = "Name of the central log archive bucket."
  value       = aws_s3_bucket.logs.bucket
}

output "log_archive_bucket_arn" {
  description = "ARN of the central log archive bucket."
  value       = aws_s3_bucket.logs.arn
}

output "log_archive_kms_key_arn" {
  description = "ARN of the KMS key used to encrypt the log archive."
  value       = aws_kms_key.logs.arn
}

output "organization_trail_arn" {
  description = "ARN of the organization CloudTrail trail."
  value       = aws_cloudtrail.organization.arn
}

output "organization_trail_name" {
  description = "Name of the organization CloudTrail trail."
  value       = aws_cloudtrail.organization.name
}

output "cloudtrail_log_group_name" {
  description = "Name of the CloudWatch Logs group that receives trail events."
  value       = aws_cloudwatch_log_group.trail.name
}

output "cloudtrail_log_group_arn" {
  description = "ARN of the CloudWatch Logs group that receives trail events."
  value       = aws_cloudwatch_log_group.trail.arn
}
