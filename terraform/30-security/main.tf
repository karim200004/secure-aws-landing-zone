###############################################################################
# Part 4b - Security services and organization guardrails
#
# Creates:
#   - AWS Config recorder in every account, aggregator in Security Tooling
#   - Three organization Config managed rules, scoped to Security Tooling
#   - GuardDuty delegated administrator and organization auto-enable
#   - Security Hub delegated administrator, FSBP in Security Tooling
#   - IAM Access Analyzer organization analyzer
#
# Monitoring alarms and the SNS topic live in monitoring.tf.
#
# Run from the management account. Member-account resources use
# OrganizationAccountAccessRole.
#
# Reference implementation for the course deliverable; not deployed.
###############################################################################

provider "aws" {
  region = var.aws_region
}

provider "aws" {
  alias  = "log_archive"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_ids.log_archive}:role/${var.account_role_name}"
  }
}

provider "aws" {
  alias  = "security_tooling"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_ids.security_tooling}:role/${var.account_role_name}"
  }
}

provider "aws" {
  alias  = "shared_services"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_ids.shared_services}:role/${var.account_role_name}"
  }
}

provider "aws" {
  alias  = "production"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_ids.production}:role/${var.account_role_name}"
  }
}

provider "aws" {
  alias  = "development"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_ids.development}:role/${var.account_role_name}"
  }
}

provider "aws" {
  alias  = "sandbox"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_ids.sandbox}:role/${var.account_role_name}"
  }
}

data "aws_partition" "current" {}

locals {
  common_tags = {
    Project    = "ROWAD"
    ManagedBy  = "terraform"
    Repository = "secure-aws-landing-zone"
    Part       = "4-security"
  }

  log_bucket_arn   = "arn:${data.aws_partition.current.partition}:s3:::${var.log_bucket_name}"
  config_role_name = "lz-config-recorder"

  # Cost guardrail: the rules are created as organization rules but evaluated
  # only in Security Tooling. Remove excluded_accounts to evaluate every
  # account; see the README for the cost impact.
  config_rules = {
    CLOUD_TRAIL_ENABLED              = "lz-cloudtrail-enabled"
    IAM_ROOT_ACCESS_KEY_CHECK        = "lz-root-access-key-check"
    S3_BUCKET_PUBLIC_READ_PROHIBITED = "lz-s3-public-read-prohibited"
  }

  config_rule_excluded_accounts = [
    for name, id in var.account_ids : id if name != "security_tooling"
  ]
}

# ---------------------------------------------------------------------------
# Config recorder in every account
# ---------------------------------------------------------------------------
module "config_management" {
  source = "../modules/config-baseline"

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

module "config_log_archive" {
  source = "../modules/config-baseline"

  providers = {
    aws = aws.log_archive
  }

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

module "config_security_tooling" {
  source = "../modules/config-baseline"

  providers = {
    aws = aws.security_tooling
  }

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

module "config_shared_services" {
  source = "../modules/config-baseline"

  providers = {
    aws = aws.shared_services
  }

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

module "config_production" {
  source = "../modules/config-baseline"

  providers = {
    aws = aws.production
  }

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

module "config_development" {
  source = "../modules/config-baseline"

  providers = {
    aws = aws.development
  }

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

module "config_sandbox" {
  source = "../modules/config-baseline"

  providers = {
    aws = aws.sandbox
  }

  bucket_name = var.log_bucket_name
  bucket_arn  = local.log_bucket_arn
  kms_key_arn = var.log_kms_key_arn
  role_name   = local.config_role_name
  tags        = local.common_tags
}

# ---------------------------------------------------------------------------
# Config organization aggregator in Security Tooling
# ---------------------------------------------------------------------------
# The aggregator must run in the Config delegated administrator account.
resource "aws_organizations_delegated_administrator" "config" {
  account_id        = var.account_ids.security_tooling
  service_principal = "config.amazonaws.com"
}

data "aws_iam_policy_document" "config_aggregator_assume" {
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
      values   = [var.account_ids.security_tooling]
    }
  }
}

resource "aws_iam_role" "config_aggregator" {
  provider = aws.security_tooling

  name               = "lz-config-aggregator"
  assume_role_policy = data.aws_iam_policy_document.config_aggregator_assume.json

  tags = merge(local.common_tags, {
    Name = "lz-config-aggregator"
  })
}

data "aws_iam_policy_document" "config_aggregator" {
  statement {
    sid    = "ReadOrganization"
    effect = "Allow"

    actions = [
      "organizations:DescribeOrganization",
      "organizations:ListAccounts",
      "organizations:ListAWSServiceAccessForOrganization",
      "organizations:ListDelegatedAdministrators",
    ]

    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "config_aggregator" {
  provider = aws.security_tooling

  name   = "lz-config-aggregator"
  role   = aws_iam_role.config_aggregator.id
  policy = data.aws_iam_policy_document.config_aggregator.json
}

resource "aws_config_configuration_aggregator" "organization" {
  provider = aws.security_tooling

  name = "lz-org-aggregator"

  organization_aggregation_source {
    all_regions = true
    role_arn    = aws_iam_role.config_aggregator.arn
  }

  depends_on = [
    aws_iam_role_policy.config_aggregator,
    aws_organizations_delegated_administrator.config,
  ]
}

# ---------------------------------------------------------------------------
# Organization Config rules
#
# All accounts must have a recorder. The rules are excluded from every account
# except Security Tooling to keep the lab cost predictable.
# ---------------------------------------------------------------------------
resource "aws_config_organization_managed_rule" "this" {
  for_each = var.enable_config_rules ? local.config_rules : {}

  name                        = each.value
  rule_identifier             = each.key
  maximum_execution_frequency = "TwentyFour_Hours"
  excluded_accounts           = local.config_rule_excluded_accounts
}

# ---------------------------------------------------------------------------
# IAM Access Analyzer delegated administrator and organization analyzer
# ---------------------------------------------------------------------------
resource "aws_organizations_delegated_administrator" "access_analyzer" {
  account_id        = var.account_ids.security_tooling
  service_principal = "access-analyzer.amazonaws.com"
}

resource "aws_accessanalyzer_analyzer" "organization" {
  provider = aws.security_tooling

  analyzer_name = "lz-org-analyzer"
  type          = "ORGANIZATION"

  tags = merge(local.common_tags, {
    Name = "lz-org-analyzer"
  })

  depends_on = [aws_organizations_delegated_administrator.access_analyzer]
}

# ---------------------------------------------------------------------------
# GuardDuty
#
# The management account designates Security Tooling as delegated
# administrator. GuardDuty is auto-enabled in all member accounts.
# ---------------------------------------------------------------------------
resource "aws_guardduty_organization_admin_account" "this" {
  admin_account_id = var.account_ids.security_tooling
}

resource "aws_guardduty_detector" "security_tooling" {
  provider = aws.security_tooling

  enable                       = true
  finding_publishing_frequency = "SIX_HOURS"

  tags = merge(local.common_tags, {
    Name = "lz-security-tooling-guardduty"
  })
}

resource "aws_guardduty_organization_configuration" "this" {
  provider = aws.security_tooling

  detector_id                      = aws_guardduty_detector.security_tooling.id
  auto_enable_organization_members = "ALL"

  depends_on = [aws_guardduty_organization_admin_account.this]
}

# ---------------------------------------------------------------------------
# Security Hub
#
# Security Tooling is the delegated administrator and runs FSBP. Member
# accounts are not auto-enabled in this reference because Security Hub charges
# per security check per account; enable auto_enable in a funded deployment.
# GuardDuty findings from member accounts still arrive in the administrator
# account, where Security Hub ingests them.
# ---------------------------------------------------------------------------
resource "aws_securityhub_organization_admin_account" "this" {
  admin_account_id = var.account_ids.security_tooling
}

resource "aws_securityhub_account" "security_tooling" {
  provider = aws.security_tooling

  enable_default_standards = false

  depends_on = [aws_securityhub_organization_admin_account.this]
}

resource "aws_securityhub_standards_subscription" "fsbp" {
  provider = aws.security_tooling

  standards_arn = "arn:${data.aws_partition.current.partition}:securityhub:${var.aws_region}::standards/aws-foundational-security-best-practices/v/1.0.0"

  depends_on = [aws_securityhub_account.security_tooling]

  timeouts {
    create = "30m"
  }
}

resource "aws_securityhub_organization_configuration" "this" {
  provider = aws.security_tooling

  auto_enable           = false
  auto_enable_standards = "NONE"

  depends_on = [
    aws_securityhub_organization_admin_account.this,
    aws_securityhub_account.security_tooling,
  ]
}

resource "aws_securityhub_finding_aggregator" "this" {
  provider = aws.security_tooling

  linking_mode = "ALL_REGIONS"

  depends_on = [aws_securityhub_account.security_tooling]
}
