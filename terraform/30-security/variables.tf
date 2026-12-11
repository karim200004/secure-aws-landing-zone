variable "aws_region" {
  description = "Primary Region for security services and alarms."
  type        = string
  default     = "us-east-1"
}

variable "account_ids" {
  description = "All project account IDs."
  type = object({
    management       = string
    log_archive      = string
    security_tooling = string
    shared_services  = string
    production       = string
    development      = string
    sandbox          = string
  })

  validation {
    condition = alltrue([
      for id in values(var.account_ids) : can(regex("^[0-9]{12}$", id))
    ])
    error_message = "Every account ID must be a 12-digit number."
  }
}

variable "account_role_name" {
  description = "Cross-account role assumed in member accounts."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "log_bucket_name" {
  description = "Name of the central Log Archive S3 bucket created by Part 4a."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.log_bucket_name))
    error_message = "log_bucket_name must be a valid S3 bucket name (3-63 lowercase characters)."
  }
}

variable "log_kms_key_arn" {
  description = "ARN of the Log Archive KMS key created by Part 4a."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-zA-Z-]*:kms:", var.log_kms_key_arn))
    error_message = "log_kms_key_arn must be a KMS key ARN."
  }
}

variable "cloudtrail_log_group_name" {
  description = "CloudWatch Logs group that receives organization trail events."
  type        = string
  default     = "/aws/cloudtrail/lz-org-trail"
}

variable "alarm_email" {
  description = "Optional email address for security alarm notifications. Leave null to create the topic without a subscription."
  type        = string
  default     = null

  validation {
    condition     = var.alarm_email == null || can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alarm_email))
    error_message = "alarm_email must be a valid email address or null."
  }
}

variable "enable_config_rules" {
  description = "Create the three organization Config rules. Rules are scoped to Security Tooling to keep lab cost low."
  type        = bool
  default     = true
}
