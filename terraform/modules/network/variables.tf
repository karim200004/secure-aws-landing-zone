variable "name" {
  description = "Name prefix for the VPC and its resources."
  type        = string
}

variable "display_name" {
  description = "Name shown in the AWS console. Defaults to var.name. Changing it only updates Name tags."
  type        = string
  default     = null
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones to use (1-3)."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 1 && var.az_count <= 3
    error_message = "az_count must be between 1 and 3."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the public subnets, one per AZ."
  type        = list(string)
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for the private application subnets, one per AZ."
  type        = list(string)
}

variable "private_data_subnet_cidrs" {
  description = "CIDR blocks for the private data subnets, one per AZ. May be empty."
  type        = list(string)
  default     = []
}

variable "enable_nat_gateway" {
  description = "Create a single NAT Gateway for private-app egress. Disabled by default for cost control."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Deliver VPC Flow Logs to the central Log Archive bucket."
  type        = bool
  default     = true
}

variable "flow_logs_bucket_arn" {
  description = "ARN of the Log Archive S3 bucket for Flow Logs. Required when enable_flow_logs is true."
  type        = string
  default     = null

  validation {
    condition     = var.flow_logs_bucket_arn == null || can(regex("^arn:aws:s3:::", var.flow_logs_bucket_arn))
    error_message = "flow_logs_bucket_arn must be an S3 bucket ARN."
  }
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

locals {
  subnet_counts_valid = (
    length(var.public_subnet_cidrs) == var.az_count &&
    length(var.private_app_subnet_cidrs) == var.az_count &&
    (length(var.private_data_subnet_cidrs) == 0 || length(var.private_data_subnet_cidrs) == var.az_count)
  )
}

check "subnet_counts" {
  assert {
    condition     = local.subnet_counts_valid
    error_message = "Subnet CIDR lists must each contain az_count entries (private_data may be empty)."
  }
}

check "flow_logs_bucket" {
  assert {
    condition     = !var.enable_flow_logs || var.flow_logs_bucket_arn != null
    error_message = "flow_logs_bucket_arn must be set when enable_flow_logs is true."
  }
}
