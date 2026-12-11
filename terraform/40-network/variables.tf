variable "aws_region" {
  description = "Region for all VPC resources."
  type        = string
  default     = "us-east-1"
}

variable "account_ids" {
  description = "Workload account IDs."
  type = object({
    production  = string
    development = string
    sandbox     = string
  })

  validation {
    condition = alltrue([
      for id in values(var.account_ids) : can(regex("^[0-9]{12}$", id))
    ])
    error_message = "Every account ID must be a 12-digit number."
  }
}

variable "account_role_name" {
  description = "Cross-account role assumed in each workload account."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "flow_logs_bucket_arn" {
  description = "ARN of the central Log Archive S3 bucket for VPC Flow Logs."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:s3:::", var.flow_logs_bucket_arn))
    error_message = "flow_logs_bucket_arn must be an S3 bucket ARN."
  }
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs to the Log Archive bucket."
  type        = bool
  default     = true
}
