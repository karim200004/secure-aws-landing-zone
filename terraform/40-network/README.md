# Part 3 — Network baseline

Deploys the 3-tier VPC design to Production, Development, and Sandbox.

## CIDR plan

| Account | VPC | CIDR | Public | Private app | Private data | AZs |
|---|---|---|---|---|---|---|
| Production | `ROWAD-Production-VPC` | `10.10.0.0/16` | `10.10.0.0/24`, `10.10.1.0/24` | `10.10.10.0/24`, `10.10.11.0/24` | `10.10.20.0/24`, `10.10.21.0/24` | 2 |
| Development | `ROWAD-Development-VPC` | `10.20.0.0/16` | `10.20.0.0/24`, `10.20.1.0/24` | `10.20.10.0/24`, `10.20.11.0/24` | `10.20.20.0/24`, `10.20.21.0/24` | 2 |
| Sandbox | `ROWAD-Sandbox-VPC` | `10.30.0.0/16` | `10.30.0.0/24` | `10.30.10.0/24` | `10.30.20.0/24` | 1 |

The ranges do not overlap Shared Services (`10.0.0.0/20`) or the pre-existing sandbox account.

## What the module creates

- VPC with DNS support and DNS hostnames.
- Public, private-app, and private-data subnets.
- Internet Gateway and public route table.
- **No NAT Gateway by default.** `enable_nat_gateway = true` creates one NAT in the first public subnet.
- S3 and DynamoDB gateway endpoints (free) attached to the private route tables.
- Security groups:
  - Web: 80/443 from the internet, egress only to the app tier.
  - App: 8080 from web, 3306 to data, 443 to AWS APIs.
  - Data: 3306 from app, **no egress**.
- Network ACLs per tier. The data tier has no internet path.
- VPC Flow Logs to the central Log Archive S3 bucket (optional, enabled by default).

## Why no NAT Gateway

A NAT Gateway costs about $33/month plus data processing. For a course lab with no private egress requirement, it is unnecessary. Gateway endpoints provide private access to S3 and DynamoDB at no charge. If a workload needs package downloads, enable NAT for that account only:

```hcl
enable_nat_gateway = true
```

## Prerequisites

1. Part 1 applied: Production, Development, and Sandbox accounts exist.
2. Part 4a applied: the Log Archive bucket exists and its policy allows Flow Logs from these accounts.
3. The caller can assume `OrganizationAccountAccessRole` in each workload account.
4. `flow_logs_bucket_arn` is set from `terraform/20-logging` output.

## Commands

```powershell
cd terraform/40-network
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in account IDs and the Log Archive bucket ARN
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part3.tfplan
```

Expected plan (approximate, per account):

- 1 VPC, 1 Internet Gateway
- 2 public, 2 private-app, 2 private-data subnets (Sandbox: 1 each)
- 3 route tables, 1 public route, 0 NAT routes
- 2 gateway endpoints
- 3 security groups
- 3 network ACLs and 6 associations
- 1 Flow Log

## Deployment status

This stack is **deployed and verified** (2 December 2026): 3 VPCs (`ROWAD-*`), 15 subnets, 3 Flow Logs ACTIVE, security groups with explicit egress rules, and no NAT Gateway. `terraform plan` reports no drift.

## Cost

| Item | Monthly |
|---|---|
| VPC, subnets, route tables, IGW, SGs, NACLs | $0 |
| Gateway endpoints | $0 |
| Flow Logs to S3 | < $1 for lab traffic |
| NAT Gateway | **$0** (disabled) |

## Security notes

- No inbound SSH or RDP. Use Systems Manager Session Manager if an instance is required.
- The data tier has no egress and no internet route.
- The web tier is the only tier with a public IP mapping.
- Flow Logs provide network evidence for Part 4 and the testing phase.
