###############################################################################
# Part 2 - IAM Identity Center
#
# Creates:
#   - 5 Identity Center groups
#   - 5 permission sets
#   - Account assignments for each group
#
# Run from the AWS Organizations management account, in the Region where the
# Identity Center instance lives (us-east-1 in this project).
#
# This is a reference implementation for the course deliverable. It is
# validated with `terraform validate`; it is not deployed to a live account.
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
}

locals {
  permission_sets = {
    "LZ-Admin" = {
      description      = "Full administrative access for the platform team."
      session_duration = "PT4H"
      managed_policies = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
    "LZ-SecurityAudit" = {
      description      = "Read-only security audit access."
      session_duration = "PT8H"
      managed_policies = [
        "arn:aws:iam::aws:policy/SecurityAudit",
        "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess",
      ]
    }
    "LZ-Developer" = {
      description      = "Power user access for development and sandbox accounts."
      session_duration = "PT8H"
      managed_policies = ["arn:aws:iam::aws:policy/PowerUserAccess"]
    }
    "LZ-Auditor" = {
      description      = "Read-only audit access across the organization."
      session_duration = "PT8H"
      managed_policies = [
        "arn:aws:iam::aws:policy/ReadOnlyAccess",
        "arn:aws:iam::aws:policy/SecurityAudit",
      ]
    }
    "LZ-Finance" = {
      description      = "Billing and cost visibility for the finance group."
      session_duration = "PT8H"
      managed_policies = ["arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess"]
    }
  }

  groups = {
    "Cloud-Admins"  = "Platform administrators with break-glass capability."
    "Security-Team" = "Security operations, detection, and response."
    "Developers"    = "Application developers for development and sandbox."
    "Auditors"      = "Internal and external audit read-only access."
    "Finance"       = "Billing and cost management visibility."
  }

  # Each entry grants one permission set to one group in a list of accounts.
  # Multiple entries for the same group are allowed when the permission set
  # differs by account (for example, Security-Team is admin only in Security
  # Tooling and read-only everywhere else).
  group_access = [
    {
      group          = "Cloud-Admins"
      permission_set = "LZ-Admin"
      accounts       = keys(var.account_ids)
    },
    {
      group          = "Security-Team"
      permission_set = "LZ-Admin"
      accounts       = ["security_tooling"]
    },
    {
      group          = "Security-Team"
      permission_set = "LZ-SecurityAudit"
      accounts = [
        "management",
        "log_archive",
        "shared_services",
        "production",
        "development",
        "sandbox",
      ]
    },
    {
      group          = "Developers"
      permission_set = "LZ-Developer"
      accounts       = ["development", "sandbox"]
    },
    {
      group          = "Auditors"
      permission_set = "LZ-Auditor"
      accounts       = keys(var.account_ids)
    },
    {
      group          = "Finance"
      permission_set = "LZ-Finance"
      accounts       = ["management"]
    },
  ]

  assignments = merge([
    for entry in local.group_access : {
      for account in entry.accounts : "${entry.group}-${entry.permission_set}-${account}" => {
        group          = entry.group
        permission_set = entry.permission_set
        account        = account
      }
    }
  ]...)

  # Stable keys for managed policy attachments: one attachment per
  # permission set and AWS managed policy.
  managed_policy_attachments = merge([
    for ps_name, ps in local.permission_sets : {
      for policy_arn in ps.managed_policies : "${ps_name}-${basename(policy_arn)}" => {
        permission_set = ps_name
        policy_arn     = policy_arn
      }
    }
  ]...)
}

# ---------------------------------------------------------------------------
# Groups
# ---------------------------------------------------------------------------
resource "aws_identitystore_group" "this" {
  for_each = local.groups

  identity_store_id = var.identity_store_id
  display_name      = each.key
  description       = each.value
}

# ---------------------------------------------------------------------------
# Permission sets
# ---------------------------------------------------------------------------
resource "aws_ssoadmin_permission_set" "this" {
  for_each = local.permission_sets

  instance_arn     = var.instance_arn
  name             = each.key
  description      = each.value.description
  session_duration = each.value.session_duration
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each = local.managed_policy_attachments

  instance_arn       = var.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  managed_policy_arn = each.value.policy_arn
}

# ---------------------------------------------------------------------------
# Account assignments
#
# The assignment resource also provisions the permission set to the target
# account, so it must wait for the managed policies to be attached.
# ---------------------------------------------------------------------------
resource "aws_ssoadmin_account_assignment" "this" {
  for_each = local.assignments

  instance_arn       = var.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  principal_id       = aws_identitystore_group.this[each.value.group].group_id
  principal_type     = "GROUP"
  target_id          = var.account_ids[each.value.account]
  target_type        = "AWS_ACCOUNT"

  depends_on = [aws_ssoadmin_managed_policy_attachment.this]
}
