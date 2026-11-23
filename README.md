# Secure AWS Landing Zone & Multi-Account Governance

Academic project implementing a secure, governed AWS landing zone with AWS Organizations, IAM Identity Center, a segmented VPC baseline, and centralized logging/detection.

**Scope:** Parts 1–4 of the project brief. Parts 5+ (SCPs, tag policies, dashboards, advanced automation) are documented as future work.

**Status:** Phase 0 complete, Part 1 in progress.

---

## Architecture at a glance

```
Root
├── Management account
│   ├── AWS Organizations
│   ├── IAM Identity Center
│   ├── Organization CloudTrail
│   └── Organization budget
├── Security OU
│   ├── Log Archive          S3 + KMS, immutable logs
│   └── Security Tooling     GuardDuty, Security Hub, Config aggregator, Access Analyzer
├── Infrastructure OU
│   └── Shared Services      Terraform state, shared artifacts
├── Workloads OU
│   ├── Production           VPC 10.10.0.0/16
│   └── Development          VPC 10.20.0.0/16
└── Sandbox OU
    └── Sandbox              VPC 10.30.0.0/16
```

See `documentation/phase-0-analysis.md` for the full design analysis, requirement traceability, cost model, and conflict resolutions.

---

## Repository layout

```
secure-aws-landing-zone/
├── architecture/              Diagrams (PNG)
├── terraform/
│   ├── 00-bootstrap/          Organization, OUs, accounts, budget
│   ├── 10-identity/           IAM Identity Center (Part 2)
│   ├── 20-logging/            Log Archive, KMS, organization trail (Part 4)
│   ├── 30-security/           Config, GuardDuty, Security Hub, Access Analyzer (Part 4)
│   ├── 40-network/            VPC baseline (Part 3)
│   └── modules/               Reusable modules
├── policies/
│   ├── iam/                   Custom IAM policies
│   ├── trust/                 Trust policies
│   └── boundaries/            Permission boundaries
├── tests/                     Test plans and recorded evidence
├── screenshots/               Console evidence
├── documentation/             Architecture, implementation, security controls
└── .gitignore
```

---

## Prerequisites

- AWS CLI v2 configured with a profile that can administer the management account.
- Terraform >= 1.10 (S3 native state locking).
- Git.
- The management account must be activated for AWS services (EC2, S3, Config).
- **Root MFA enabled** on the management account.
- **No root access keys.**
- Cost Explorer enabled in the management account (required by AWS Budgets).
- Six unique root email addresses for the member accounts (Gmail plus aliases work).

---

## Part 1 — deploy the organization

```powershell
cd terraform/00-bootstrap
Copy-Item terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars: confirm emails, budget, and set root_mfa_confirmed = true
terraform init
terraform fmt
terraform validate
terraform plan -out=part1.tfplan
terraform apply part1.tfplan
```

The plan is reviewed before every apply. Do not run `terraform destroy` on this stack: it contains account resources protected by `prevent_destroy`.

---

## Cost warning

Part 1 creates no paid resources. The organization, OUs, accounts, IAM, and budgets are free (the first two budgets per account are free). Parts 3–4 introduce paid services; see the cost model in `documentation/phase-0-analysis.md`.

**Do not enable NAT Gateway, CloudTrail data events, or interface VPC endpoints without reviewing the cost impact.**

---

## Security notes

- Human access is designed around IAM Identity Center; no permanent human IAM users.
- A temporary bootstrap IAM user may be used for Terraform and must be deleted at project end.
- Account closure is irreversible; Terraform is configured with `prevent_destroy` on the organization, OUs, and accounts.
- Root MFA and root access-key status are verified manually because AWS exposes no API to enable root MFA.
- Account IDs and emails are kept out of committed files; real values live in `terraform.tfvars` (gitignored) and Terraform state (never committed).
