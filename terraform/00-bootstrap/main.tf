###############################################################################
# Secure AWS Landing Zone - Part 1 bootstrap
#
# Run this configuration from the AWS Organizations management account.
#
# Creates:
#   - AWS Organization with All Features
#   - Four OUs: Security, Infrastructure, Workloads, Sandbox
#   - Six member accounts
#   - One organization-wide monthly budget (50/80/100% alerts)
#   - A strong IAM account password policy
#
# Does NOT create workloads, SCPs, logging, or detection resources.
# Those belong to Parts 2-4 and Part 5.
###############################################################################

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.default_tags
  }
}

data "aws_caller_identity" "current" {}

locals {
  default_tags = {
    Project    = var.project_name
    ManagedBy  = "terraform"
    Repository = "secure-aws-landing-zone"
  }

  # Account inventory. The `ou` value is a key into local.ou_ids.
  accounts = {
    log_archive = {
      name        = "ROWAD-Security-Log-Archive"
      email       = var.account_emails.log_archive
      ou          = "security"
      environment = "security"
      data_class  = "confidential"
    }
    security_tooling = {
      name        = "ROWAD-Security-Tooling"
      email       = var.account_emails.security_tooling
      ou          = "security"
      environment = "security"
      data_class  = "confidential"
    }
    shared_services = {
      name        = "ROWAD-Infra-Shared-Services"
      email       = var.account_emails.shared_services
      ou          = "infrastructure"
      environment = "shared"
      data_class  = "internal"
    }
    production = {
      name        = "ROWAD-Workloads-Prod"
      email       = var.account_emails.production
      ou          = "workloads"
      environment = "prod"
      data_class  = "confidential"
    }
    development = {
      name        = "ROWAD-Workloads-Dev"
      email       = var.account_emails.development
      ou          = "workloads"
      environment = "dev"
      data_class  = "internal"
    }
    sandbox = {
      name        = "ROWAD-Sandbox"
      email       = var.account_emails.sandbox
      ou          = "sandbox"
      environment = "sandbox"
      data_class  = "internal"
    }
  }

  ou_ids = {
    security       = aws_organizations_organizational_unit.security.id
    infrastructure = aws_organizations_organizational_unit.infrastructure.id
    workloads      = aws_organizations_organizational_unit.workloads.id
    sandbox        = aws_organizations_organizational_unit.sandbox.id
  }
}

# ---------------------------------------------------------------------------
# Organization
# ---------------------------------------------------------------------------
resource "aws_organizations_organization" "this" {
  feature_set = "ALL"

  # Trusted access for services used in Parts 2-4. This only enables the
  # integration; it does not deploy the services.
  aws_service_access_principals = [
    "access-analyzer.amazonaws.com",
    # Required for aws_organizations_account to rename accounts in place.
    "account.amazonaws.com",
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    # Added automatically when Config is delegated to an administrator account;
    # declared here so Terraform does not try to remove it.
    "config-multiaccountsetup.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com",
  ]

  # SCPs are enabled at the root, but no SCPs are created in Parts 1-4.
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]

  lifecycle {
    prevent_destroy = true
  }
}

# ---------------------------------------------------------------------------
# Organizational Units
# ---------------------------------------------------------------------------
resource "aws_organizations_organizational_unit" "security" {
  name      = "Security"
  parent_id = aws_organizations_organization.this.roots[0].id

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_organizational_unit" "infrastructure" {
  name      = "Infrastructure"
  parent_id = aws_organizations_organization.this.roots[0].id

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_organizational_unit" "sandbox" {
  name      = "Sandbox"
  parent_id = aws_organizations_organization.this.roots[0].id

  lifecycle {
    prevent_destroy = true
  }
}

# ---------------------------------------------------------------------------
# Member accounts
# ---------------------------------------------------------------------------
resource "aws_organizations_account" "this" {
  for_each = local.accounts

  name      = each.value.name
  email     = each.value.email
  parent_id = local.ou_ids[each.value.ou]
  role_name = "OrganizationAccountAccessRole"

  # Billing access in member accounts is restricted to the root user. The
  # Finance group receives billing visibility through the management account.
  iam_user_access_to_billing = "DENY"

  tags = merge(local.default_tags, {
    Environment = each.value.environment
    DataClass   = each.value.data_class
    Owner       = var.account_owner
    CostCenter  = var.cost_center
  })

  # Account closure is irreversible. Terraform must never close an account.
  close_on_deletion = false

  lifecycle {
    prevent_destroy = true

    # The Organizations API cannot read role_name after creation, so without
    # this Terraform would show a permanent diff.
    ignore_changes = [role_name]
  }

  timeouts {
    create = "30m"
    update = "30m"
    delete = "30m"
  }
}

# ---------------------------------------------------------------------------
# Organization-wide monthly budget
# ---------------------------------------------------------------------------
resource "aws_budgets_budget" "organization_monthly" {
  name         = "lz-org-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  # Forecasted alert provides an early warning before the hard limit is hit.
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  tags = merge(local.default_tags, {
    Environment = "management"
  })
}

# ---------------------------------------------------------------------------
# IAM account password policy
#
# Applies to IAM users only. Identity Center users use the Identity Center
# password policy, configured in Part 2.
# ---------------------------------------------------------------------------
resource "aws_iam_account_password_policy" "this" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = true
  allow_users_to_change_password = true
  hard_expiry                    = false
  max_password_age               = 90
  password_reuse_prevention      = 24
}

# ---------------------------------------------------------------------------
# Manual security gate
#
# Root MFA cannot be enabled through Terraform or the IAM API. This gate
# blocks plan/apply until the operator confirms it has been enabled manually.
# ---------------------------------------------------------------------------
resource "terraform_data" "root_mfa_gate" {
  lifecycle {
    precondition {
      condition     = var.root_mfa_confirmed
      error_message = "Enable MFA on the management account root user, verify it, then set root_mfa_confirmed = true."
    }
  }
}
