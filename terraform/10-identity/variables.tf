variable "aws_region" {
  description = "Region where the IAM Identity Center instance lives."
  type        = string
  default     = "us-east-1"
}

variable "instance_arn" {
  description = "ARN of the IAM Identity Center instance. Get it with: aws sso-admin list-instances."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:sso:::instance/ssoins-[a-z0-9]+$", var.instance_arn))
    error_message = "instance_arn must look like arn:aws:sso:::instance/ssoins-xxxxxxxxxxxxxxxx."
  }
}

variable "identity_store_id" {
  description = "Identity Store ID associated with the Identity Center instance."
  type        = string

  validation {
    condition     = can(regex("^d-[a-z0-9]+$", var.identity_store_id))
    error_message = "identity_store_id must look like d-xxxxxxxxxx."
  }
}

variable "account_ids" {
  description = "Map of logical account name to AWS account ID. Includes the management account."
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
