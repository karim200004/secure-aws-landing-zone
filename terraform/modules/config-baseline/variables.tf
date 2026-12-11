variable "bucket_name" {
  description = "Name of the central Log Archive S3 bucket."
  type        = string
}

variable "bucket_arn" {
  description = "ARN of the central Log Archive S3 bucket."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt delivered Config objects."
  type        = string
}

variable "role_name" {
  description = "Name of the IAM role assumed by AWS Config. Must match the name allowed by the bucket and key policies."
  type        = string
  default     = "lz-config-recorder"
}

variable "tags" {
  description = "Tags applied to the IAM role."
  type        = map(string)
  default     = {}
}
