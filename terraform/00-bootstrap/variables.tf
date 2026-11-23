variable "aws_region" {
  description = "Primary AWS Region for the landing zone."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project tag applied to resources."
  type        = string
  default     = "Secure-AWS-Landing-Zone"
}

variable "account_owner" {
  description = "Owner tag applied to member accounts."
  type        = string
}

variable "cost_center" {
  description = "CostCenter tag applied to member accounts."
  type        = string
  default     = "CC-1001"
}

variable "monthly_budget_usd" {
  description = "Organization-wide monthly budget in USD."
  type        = number
  default     = 20

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "The monthly budget must be greater than zero."
  }
}

variable "budget_notification_email" {
  description = "Email address that receives budget alerts."
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.budget_notification_email))
    error_message = "The budget notification email must be a valid email address."
  }
}

variable "account_emails" {
  description = "Unique root email address for each member account."
  type = object({
    log_archive      = string
    security_tooling = string
    shared_services  = string
    production       = string
    development      = string
    sandbox          = string
  })
}

variable "root_mfa_confirmed" {
  description = "Set to true only after root MFA has been enabled and verified on the management account."
  type        = bool
  default     = false
}
