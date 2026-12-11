# Team Integration & Handoff Plan

**Purpose:** Define what can be built in the current environment, what must be handed to the team, and the interface between this project's Parts 1–4 and the team's Parts 5+.

**Status:** Parts 1–4 deployed live on 2 December 2026. The environment constraints in this document describe an earlier sandbox and no longer apply; see `README.md` for the current state.

**Date:** 24 November 2026

---

## 1. Environment reality

| Environment | Account | Plan | Credits | Usable for Parts 1–4? |
|---|---|---|---|---|
| Builder ID sandbox | `<SANDBOX_ACCOUNT_ID>` ("project team") | FREE | $99.99 | **No** - SCPs deny core services |
| Standalone root | `<ACCOUNT_ID_A>` | not activated | unknown | No - requires payment method |
| Standalone root | `<ACCOUNT_ID_B>` | not activated | unknown | No - requires payment method |

### Confirmed SCP denials in the Builder ID sandbox

| SCP | Denied services |
|---|---|
| `p-2q9k2gq4` | EC2, CloudTrail, Config, GuardDuty, KMS, Lambda, DynamoDB, SNS, SQS, EventBridge, CloudFormation, Secrets Manager, SSM, ECR |
| `p-mafhjaiu` | Security Hub, IAM Access Analyzer |

### Confirmed available (read)

S3, IAM, CloudWatch, CloudWatch Logs, Organizations read, STS, Budgets (empty), Account, Free Tier.

> S3/IAM/CloudWatch **write** access has not been tested yet. It will be tested only with explicit approval, because it creates resources.

### Consequence

- **Part 1** — cannot be deployed: member account cannot create OUs or accounts.
- **Part 2** — cannot be deployed: no Identity Center instance in a member account.
- **Part 3** — cannot be deployed: EC2 (and therefore VPC) is denied.
- **Part 4** — cannot be deployed: CloudTrail, Config, GuardDuty, Security Hub are denied.

The deliverable therefore becomes: **complete IaC + documentation + limited live evidence + handoff**.

---

## 2. What can be delivered

### A. Code — complete and validated

| Stack | Contents | State |
|---|---|---|
| `terraform/00-bootstrap` | Organization, 4 OUs, 6 accounts, budget, password policy, root-MFA gate | Deployed; no drift |
| `terraform/10-identity` | Identity Center groups, permission sets, 24 account assignments | Deployed; no drift |
| `terraform/20-logging` | Log archive S3 + KMS, organization trail, CloudWatch Logs copy, Config delivery permissions | Deployed; no drift |
| `terraform/30-security` | Config in every account + aggregator + 3 rules, GuardDuty, Security Hub FSBP, Access Analyzer, SNS/EventBridge, 6 alarms | Deployed; no drift |
| `terraform/40-network` | 3-tier VPC per workload account, 2 AZs (Sandbox 1), no NAT, gateway endpoints, Flow Logs | Deployed; no drift |
| `terraform/modules` | `config-baseline` and `network` modules | Deployed via the stacks |

Every stack passes `terraform fmt -check` and `terraform validate`, and every stack was applied live on 2 December 2026.

### B. Documentation

- Design baseline (`documentation/phase-0-analysis.md`) — done.
- Security purpose per control.
- Test plans and evidence templates.
- Runbooks for the team.
- This handoff contract.

### C. Limited live evidence in the sandbox

| Control | What can be demonstrated |
|---|---|
| S3 hardening | Block Public Access, versioning, SSE-S3, TLS-only bucket policy, access logging |
| IAM | Password policy, least-privilege roles and policies, trust policies |
| CloudWatch | Log group, metric filter, alarm |

**Caveat:** this demonstrates individual controls. It is not the multi-account landing zone, and it must be labelled as a partial demo in the report.

---

## 3. Inputs required from the team

The team must provide these before Parts 2–4 can target their environment.

| Input | Why it is needed | Example |
|---|---|---|
| Management account ID | Part 1 runs there | `123456789012` |
| Primary Region | All resources | `us-east-1` |
| Existing OU IDs and names | Avoid duplicates; attach policies | `ou-abcd-12345678` |
| Existing SCP IDs and attachments | Do not break their guardrails | `p-abcd1234` |
| Existing Identity Center instance ARN | Part 2 must reuse it | `arn:aws:sso:::instance/ssoins-...` |
| Existing VPC CIDRs | Avoid overlap | `10.0.0.0/16` |
| Existing log archive bucket / trail | Part 4 must reuse or create | `arn:aws:s3:::...` |
| Account naming and email convention | Create 6 accounts | `lz-...` |
| Terraform state backend | Shared state and locking | S3 bucket + lock |
| Budget owner and alert email | Cost control | `...` |
| Change window / approval process | Apply order | `...` |

Parts 1–4 were deployed live on 2 December 2026 with real values from `terraform.tfvars` (gitignored). The handoff items below are now historical; the deployed environment is the reference for Parts 5+.

---

## 4. Outputs provided to the team

These outputs are the contract between this project and Parts 5+.

| Output | Consumer |
|---|---|
| `organization_id`, `root_id` | Organization-wide policies, dashboards |
| `ou_ids` | SCP attachments, tag policies |
| `account_ids` | Cross-account roles, dashboards, automation |
| `account_role_arns` | CI/CD, break-glass automation |
| `log_archive_bucket_arn` | Central log queries, retention |
| `log_archive_kms_key_arn` | Encryption of exported logs |
| `trail_arn` | Audit evidence |
| `config_aggregator_arn` | Compliance dashboards |
| `guardduty_detector_ids` | Findings routing |
| `security_hub_arn` | Aggregated findings |

### Interface rules

1. No hard-coded account IDs anywhere in Terraform.
2. All cross-stack values are outputs, consumed as variables or via remote state.
3. State lives in S3 with encryption, versioning, Block Public Access, TLS-only policy, and native locking.
4. Account IDs and emails never appear in committed files.

---

## 5. Apply order

| Step | Stack | Account | Depends on |
|---|---|---|---|
| 1 | Part 1 — organization, OUs, accounts | Management | — |
| 2 | Part 4a — log archive bucket + KMS | Log Archive | Part 1 |
| 3 | Part 4b — organization trail + Config aggregator | Management / Security Tooling | Step 2 |
| 4 | Part 2 — Identity Center | Management | Part 1 |
| 5 | Part 3 — VPC baseline | Production, Development, Sandbox | Part 1 |
| 6 | Part 4c — GuardDuty, Security Hub, Access Analyzer | Security Tooling + members | Steps 2–3 |
| 7 | Team Parts 5+ — SCPs, tag policies, dashboards | Management | Steps 1–6 |

> Security note: in a real engagement, enable the organization trail **before** creating workloads. The order above follows the academic part numbering; the team may reorder steps 2–3 ahead of Part 3.

---

## 6. Conflict checks before any apply

- CIDR overlap with existing VPCs.
- OU name collisions.
- SCPs that deny the services being enabled.
- Identity Center already configured with groups or permission sets.
- CloudTrail already exists (duplicate trail names).
- Config recorder already exists.
- GuardDuty or Security Hub already enabled, including delegated administrator.
- S3 bucket name collisions.
- AWS account quota (default 10).
- Terraform state bucket already exists.

---

## 7. Evidence plan

| Evidence | Source | Owner | Status |
|---|---|---|---|
| `terraform validate` / `plan` output | CLI | Me | Reproducible now |
| S3 hardening | CLI + console | Me | Sandbox, pending approval |
| IAM password policy and roles | CLI + console | Me | Sandbox, pending approval |
| CloudWatch log group and alarm | CLI + console | Me | Sandbox, pending approval |
| Organization, OUs, accounts | Console | Team | Pending |
| Identity Center groups and assignments | Console | Team | Pending |
| VPCs, subnets, route tables | Console | Team | Pending |
| Trail, Config, GuardDuty, Security Hub | Console | Team | Pending |

---

## 8. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Course SCPs change or sandbox expires | Live demo lost | Capture evidence early |
| $100 credits are non-transferable and expire 2027-04-19 | Cannot fund the team account | Team bears its own cost |
| Root accounts need a payment method | No standalone deployment | Handoff to team |
| Team environment has overlapping CIDRs or OUs | Apply fails or conflicts | Collect inputs first |
| Terraform state committed | Credential/account leak | `.gitignore`, S3 backend, review |
| Account closure by `terraform destroy` | Irreversible | `prevent_destroy`, `close_on_deletion = false` |

---

## 9. Next steps

1. Collect the team inputs in Section 3.
2. Finalize `terraform.tfvars` for the team's management account.
3. Write Part 2, 3, and 4 code against the interface in Section 4.
4. Run the limited sandbox demo for evidence (S3, IAM, CloudWatch).
5. Produce the handoff package: code, docs, test plans, outputs.
