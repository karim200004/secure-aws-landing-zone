###############################################################################
# Part 3 - Network baseline
#
# Deploys the 3-tier VPC design to the three workload accounts:
#   - Production  10.10.0.0/16, 2 AZs
#   - Development 10.20.0.0/16, 2 AZs (named Secure-Landing-Zone-VPC)
#   - Sandbox     10.30.0.0/16, 1 AZ
#
# No NAT Gateway is created by default. S3 and DynamoDB gateway endpoints are
# free and provide private access to those services.
#
# Run with management-account credentials. The stack assumes
# OrganizationAccountAccessRole in each workload account.
#
# Reference implementation for the course deliverable; not deployed.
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

locals {
  common_tags = {
    Project    = "ROWAD"
    ManagedBy  = "terraform"
    Repository = "secure-aws-landing-zone"
    Part       = "3-network"
  }
}

# ---------------------------------------------------------------------------
# Production
# ---------------------------------------------------------------------------
module "production" {
  source = "../modules/network"

  providers = {
    aws = aws.production
  }

  name                     = "lz-prod-vpc"
  display_name             = "ROWAD-Production-VPC"
  vpc_cidr                 = "10.10.0.0/16"
  az_count                 = 2
  public_subnet_cidrs      = ["10.10.0.0/24", "10.10.1.0/24"]
  private_app_subnet_cidrs = ["10.10.10.0/24", "10.10.11.0/24"]
  private_data_subnet_cidrs = [
    "10.10.20.0/24",
    "10.10.21.0/24",
  ]

  enable_nat_gateway   = false
  enable_flow_logs     = var.enable_flow_logs
  flow_logs_bucket_arn = var.flow_logs_bucket_arn
  tags = merge(local.common_tags, {
    Environment = "prod"
    Account     = "production"
  })
}

# ---------------------------------------------------------------------------
# Development - primary Part 3 demonstration
# ---------------------------------------------------------------------------
module "development" {
  source = "../modules/network"

  providers = {
    aws = aws.development
  }

  name                     = "Secure-Landing-Zone-VPC"
  display_name             = "ROWAD-Development-VPC"
  vpc_cidr                 = "10.20.0.0/16"
  az_count                 = 2
  public_subnet_cidrs      = ["10.20.0.0/24", "10.20.1.0/24"]
  private_app_subnet_cidrs = ["10.20.10.0/24", "10.20.11.0/24"]
  private_data_subnet_cidrs = [
    "10.20.20.0/24",
    "10.20.21.0/24",
  ]

  enable_nat_gateway   = false
  enable_flow_logs     = var.enable_flow_logs
  flow_logs_bucket_arn = var.flow_logs_bucket_arn
  tags = merge(local.common_tags, {
    Environment = "dev"
    Account     = "development"
  })
}

# ---------------------------------------------------------------------------
# Sandbox - single AZ
# ---------------------------------------------------------------------------
module "sandbox" {
  source = "../modules/network"

  providers = {
    aws = aws.sandbox
  }

  name                     = "lz-sandbox-vpc"
  display_name             = "ROWAD-Sandbox-VPC"
  vpc_cidr                 = "10.30.0.0/16"
  az_count                 = 1
  public_subnet_cidrs      = ["10.30.0.0/24"]
  private_app_subnet_cidrs = ["10.30.10.0/24"]
  private_data_subnet_cidrs = [
    "10.30.20.0/24",
  ]

  enable_nat_gateway   = false
  enable_flow_logs     = var.enable_flow_logs
  flow_logs_bucket_arn = var.flow_logs_bucket_arn
  tags = merge(local.common_tags, {
    Environment = "sandbox"
    Account     = "sandbox"
  })
}
