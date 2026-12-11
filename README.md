# Secure AWS Landing Zone & Multi-Account Governance

Academic project implementing a secure, governed AWS landing zone with AWS Organizations, IAM Identity Center, a segmented VPC baseline, and centralized logging/detection.

**Scope:** Parts 1–4 of the project brief. Parts 5+ (SCPs, tag policies, advanced automation) are documented as future work.

**Status:** Parts 1–4 are **deployed and verified live** in the management account on 2 December 2026 (region `us-east-1`). Display names use the **ROWAD** project name. Real account IDs, emails, and keys are kept in `terraform.tfvars` (gitignored) and are not committed.

> This is a course deliverable. Committed files use placeholders. Real account IDs, emails, and keys belong in `terraform.tfvars`, which is gitignored.

---

## Architecture at a glance

```
Root
├── Management account
│   ├── AWS Organizations
│   ├── IAM Identity Center
│   ├── Organization CloudTrail + CloudWatch alarms
│   └── Organization budget
├── Security OU
│   ├── Log Archive          S3 + KMS, immutable logs
│   └── Security Tooling     GuardDuty, Security Hub, Config aggregator, Access Analyzer, SNS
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
├── architecture/              Mermaid diagrams (org, network, logging, access)
├── terraform/
│   ├── 00-bootstrap/          Organization, OUs, accounts, budget
│   ├── 10-identity/           IAM Identity Center (Part 2)
│   ├── 20-logging/            Log Archive, KMS, organization trail (Part 4a)
│   ├── 30-security/           Config, GuardDuty, Security Hub, Access Analyzer, alarms (Part 4b)
│   ├── 40-network/            VPC baseline (Part 3)
│   └── modules/
│       ├── config-baseline/   Per-account Config recorder
│       └── network/           3-tier VPC
├── policies/
│   ├── iam/                   Custom IAM policies
│   ├── trust/                 Trust policies
│   └── boundaries/            Permission boundaries
├── tests/                     Test plans and recorded evidence
├── screenshots/               Console screenshot checklist and evidence
├── documentation/             Architecture, implementation, security controls
├── scripts/                   Evidence capture helper
└── .gitignore
```

---

## Prerequisites

- Terraform >= 1.10 (S3 native state locking).
- AWS CLI v2 with a profile that can administer the management account (real deployment only).
- Git.
- **Root MFA enabled** on the management account (done). Enable it on each member root as a follow-up; AWS has no API for this.
- **No root access keys.**
- Cost Explorer enabled in the management account (required by AWS Budgets).
- Six unique root email addresses for the member accounts (Gmail plus aliases work).

---

## What is implemented

| Part | Stack | Summary | Live status |
|---|---|---|---|
| 1 | `terraform/00-bootstrap` | Organization, 4 OUs, 6 member accounts, $1 budget, password policy, root-MFA gate | Deployed; 7 accounts ACTIVE, 4 OUs, budget alerts at 50/80/100 |
| 2 | `terraform/10-identity` | 5 Identity Center groups, 5 permission sets, 24 account assignments | Deployed; all groups, sets, and assignments verified |
| 3 | `terraform/40-network` | 3-tier VPCs in Production, Development, Sandbox; no NAT; gateway endpoints; SGs, NACLs, Flow Logs | Deployed; 3 VPCs, 15 subnets, Flow Logs ACTIVE |
| 4a | `terraform/20-logging` | Log Archive bucket + KMS, organization trail, CloudWatch Logs copy | Deployed; trail logging, S3 delivery verified |
| 4b | `terraform/30-security` | Config in every account + aggregator, GuardDuty, Security Hub FSBP, Access Analyzer, 6 alarms | Deployed; FSBP READY, GuardDuty ENABLED, analyzer ACTIVE |

**ROWAD naming:** all taggable resources carry `Project = ROWAD`. The member accounts are displayed as `ROWAD-Security-Log-Archive`, `ROWAD-Security-Tooling`, `ROWAD-Infra-Shared-Services`, `ROWAD-Workloads-Prod`, `ROWAD-Workloads-Dev`, and `ROWAD-Sandbox` (renamed in place; account IDs unchanged). The VPC display names are `ROWAD-Production-VPC`, `ROWAD-Development-VPC`, and `ROWAD-Sandbox-VPC`; subnets, route tables, security groups, NACLs, and the IGW inherit the `ROWAD-…` prefix. Immutable identifiers (S3 bucket, CloudTrail trail, IAM role names, permission-set names, Config recorder) keep their original `lz-*` names because renaming them would require destroy/recreate.

---

## Run order

Apply in this order in a real environment:

1. `00-bootstrap` — organization and accounts.
2. `10-identity` — groups, permission sets, assignments.
3. `20-logging` — log archive, trail, log group.
4. `30-security` — Config, GuardDuty, Security Hub, Access Analyzer, alarms.
5. `40-network` — VPCs and Flow Logs.

`40-network` needs the log bucket ARN from `20-logging`. `30-security` needs the bucket name, KMS key ARN, and log group name from `20-logging`.

Each stack has its own README with inputs, commands, expected plan, and cost notes.

---

## Part 1 — organization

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

## Part 2 — Identity Center

```powershell
cd terraform/10-identity
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in the instance ARN, identity store ID, and account IDs
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part2.tfplan
```

## Part 3 — network

```powershell
cd terraform/40-network
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in workload account IDs and the Log Archive bucket ARN
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part3.tfplan
```

## Part 4 — logging, detection, monitoring

```powershell
cd terraform/20-logging
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in account IDs and a globally unique bucket name
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part4a.tfplan

cd ../30-security
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in account IDs, bucket name, KMS key ARN, and optional alarm email
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part4b.tfplan
```

---

## Validation evidence

- `terraform fmt -check` and `terraform validate` pass for every stack.
- All five stacks were applied live: 00-bootstrap, 10-identity, 20-logging, 40-network, 30-security.
- Part 1: 7 accounts ACTIVE, 4 OUs, budget `lz-org-monthly` at **$1**, alerts at 50/80/100.
- Part 2: 5 groups, 5 permission sets, 24 assignments.
- Part 3: 3 VPCs (`ROWAD-*`), 15 subnets, 3 Flow Logs ACTIVE, no NAT Gateway.
- Part 4a: organization trail logging, CloudTrail and Config objects delivered to the Log Archive bucket.
- Part 4b: Config recorder in 7 accounts, 3 organization rules, GuardDuty ENABLED, Security Hub FSBP READY, Access Analyzer ACTIVE, 6 alarms.
- Test plans and recorded evidence are in `tests/part-1-tests.md` through `tests/part-4-tests.md`.

---

## Known gaps and manual follow-ups

| Item | Status | Action |
|---|---|---|
| Member-account root MFA (P1-09) | **Open** — `AccountMFAEnabled: 0` in all six member accounts | Sign in to each member root in the console and register an MFA device. AWS has no API for root MFA. |
| SNS email subscription (P4-28) | **Blocked** — `PendingConfirmation` | Click the confirmation link in the subscriber inbox. |
| Flow Log delivery (P3-19) | **Partial** — Flow Logs are ACTIVE, but no objects exist | Expected: the VPCs carry no traffic because there are no instances. Delivery will start with the first workload. |
| Config aggregator data (P4-23) | **Partial** — aggregator exists | Per-account data populates as Config evaluates resources. |
| Interactive Identity Center tests (P2-13–P2-16) | **Not run** | Require a human Identity Center user; no test user was created. |
| Temporary bootstrap IAM user | **Resolved** | `lz-bootstrap-admin` and its access key were deleted on 3 December 2026; no IAM users remain. |

---

## Cost warning

The live deployment uses the **$1** organization budget. At deployment time the budget showed **$0.00 actual** and **$0.00 forecast**.

- Part 1 creates no paid resources. Part 2 is free. Part 3 is free without a NAT Gateway.
- Part 4a creates one KMS customer-managed key (~**$1/month**) plus pennies of S3 storage.
- Part 4b: Config records a small number of resources (cents), GuardDuty and Security Hub are in their 30-day trials, and CloudWatch Logs ingestion is small.
- No NAT Gateway, no EC2 instances, no CloudTrail data events, no interface VPC endpoints.

**Do not enable NAT Gateway, CloudTrail data events, interface VPC endpoints, Security Hub auto-enrollment, or additional Config rules without reviewing the cost impact.** See `terraform/30-security/README.md`.

---

## Security notes

- Human access is designed around IAM Identity Center; no permanent human IAM users.
- A temporary bootstrap IAM user (`lz-bootstrap-admin`) was used for Terraform because AWS root users cannot assume `OrganizationAccountAccessRole` (`Roles may not be assumed by root accounts`). It and its access key were deleted on 3 December 2026; no IAM users remain.
- Account closure is irreversible; Terraform is configured with `prevent_destroy` on the organization, OUs, and accounts.
- Root MFA and root access-key status are verified manually because AWS exposes no API to enable root MFA.
- Account IDs and emails are kept out of committed files; real values live in `terraform.tfvars` (gitignored) and Terraform state (never committed).
- Logs are centralized in the Log Archive account with SSE-KMS, TLS-only access, and a deny-delete bucket policy.
- Parts 1–4 do not create SCPs. Existing root-level SCPs must be inspected before any real account creation; see the handoff document.

---

## Documentation

- `architecture/README.md` — Mermaid diagrams for the organization, network, logging flow, and access model.
- `documentation/phase-0-analysis.md` — requirements, architecture, CIDRs, cost model, decisions.
- `documentation/team-integration-handoff.md` — environment constraints, feasibility, team inputs/outputs, apply order, risks.
- `policies/README.md` — managed policies in use and why boundaries/SCPs are deferred.
- `tests/` — test plans and redacted CLI evidence under `tests/evidence/`.
- `screenshots/README.md` — screenshot checklist for the submission.
- Each Terraform stack has a README with runbook details.
