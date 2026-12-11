###############################################################################
# AWS Config baseline module
#
# Creates, in one account and Region:
#   - IAM role for the configuration recorder
#   - Delivery policy to the central Log Archive bucket
#   - Configuration recorder and delivery channel
#   - Recorder enabled
#
# The central bucket policy and KMS key policy must allow the role name used
# here. Part 4a uses the same name, lz-config-recorder, in every account.
###############################################################################

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

data "aws_iam_policy_document" "assume" {
  statement {
    sid    = "AllowConfigAssumeRole"
    effect = "Allow"

    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.assume.json

  tags = merge(var.tags, {
    Name = var.role_name
  })
}

# Read-only permissions used to record resource configuration.
resource "aws_iam_role_policy_attachment" "managed" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWS_ConfigRole"
}

# Delivery permissions for the cross-account log archive bucket.
data "aws_iam_policy_document" "delivery" {
  statement {
    sid    = "AllowBucketMetadata"
    effect = "Allow"

    actions = [
      "s3:GetBucketAcl",
      "s3:GetBucketLocation",
      "s3:ListBucket",
    ]

    resources = [var.bucket_arn]
  }

  statement {
    sid    = "AllowBucketDelivery"
    effect = "Allow"

    actions = [
      "s3:PutObject",
      "s3:PutObjectAcl",
    ]

    resources = ["${var.bucket_arn}/AWSLogs/*"]

    condition {
      test     = "StringLike"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }

  statement {
    sid    = "AllowKmsEncryption"
    effect = "Allow"

    actions = [
      "kms:Decrypt",
      "kms:DescribeKey",
      "kms:GenerateDataKey*",
    ]

    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role_policy" "delivery" {
  name   = "lz-config-delivery"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.delivery.json
}

resource "aws_config_configuration_recorder" "this" {
  name     = "lz-config-recorder"
  role_arn = aws_iam_role.this.arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "this" {
  name           = "lz-config-delivery"
  s3_bucket_name = var.bucket_name
  s3_kms_key_arn = var.kms_key_arn

  depends_on = [aws_config_configuration_recorder.this]
}

resource "aws_config_configuration_recorder_status" "this" {
  name       = aws_config_configuration_recorder.this.name
  is_enabled = true

  depends_on = [
    aws_config_delivery_channel.this,
    aws_iam_role_policy.delivery,
    aws_iam_role_policy_attachment.managed,
  ]
}
