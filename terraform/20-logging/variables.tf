variable "aws_region" {
  description = "Region for the log archive and trail."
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
  description = "Cross-account role assumed in the Log Archive account."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "log_bucket_name" {
  description = "Globally unique name for the central log archive bucket."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.log_bucket_name))
    error_message = "log_bucket_name must be a valid S3 bucket name (3-63 lowercase characters)."
  }
}
