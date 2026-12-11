# Phase 0 — Environment Audit, Architecture & Decisions

**Project:** Secure AWS Landing Zone & Multi-Account Governance  
**Source design:** `System Analysis & Design Secure AWS Landing Zone & Multi-Account Governance.pdf` (23 pages)  
**Implementation scope:** Parts 1–4 of the master prompt. Parts 5+ are conceptual only.  
**Status:** SUPERSEDED — Parts 1–4 were deployed live on 2 December 2026. See `README.md` for the current state. The environment audit below describes an earlier sandbox and is kept for historical context only.

---

## 1. Source document clarification

The attached PDF is the **System Analysis & Design** document, not the original Project Proposal. It references the approved proposal and is the authoritative design baseline. Key sections used:

| Section | Content |
|---|---|
| §3.2–3.3 | Functional and non-functional requirements (FR/NFR IDs) |
| §5.2 | Account and OU structure |
| §6.2 | Identity and access design |
| §6.3 | Network design and CIDR plan |
| §6.4 | Logging, detection, compliance design |
| §6.5 | Governance and guardrails |
| §6.7 | Automation and IaC design |
| §8 | Deployment order |
| §11 | Design decisions and trade-offs |

The document lists implementation due **30 Nov 2026** and Testing & QA due **4 Dec 2026**. Today is **22 Nov 2026**; the plan below is sized for that window.

---

## 2. Environment audit

| Item | Finding | Impact |
|---|---|---|
| OS | Windows 11 | PowerShell commands used throughout |
| AWS CLI | v2.42.1 installed | Ready |
| Terraform | Not installed | Install via winget (`HashiCorp.Terraform` 1.17.2) |
| Git | Not installed | Install via winget (`Git.Git` 2.56.1) |
| VS Code | Not on PATH | Optional; install if wanted |
| Python | Not installed | Not required |
| Default AWS region | `us-east-1` | Proposed primary region |
| Default AWS identity | IAM user in member account `<SANDBOX_ACCOUNT_ID>` with `AdministratorAccess` | Not the management account |
| AWS Organization | `<ORG_ID>`, management account `<MANAGEMENT_ACCOUNT_ID>`, feature set `ALL`, SCPs enabled | Organization already exists; do not recreate |
| IAM Identity Center | Active in `us-east-1`, owned by `<MANAGEMENT_ACCOUNT_ID>`, one existing user | Reuse instance; create groups/users/permission sets |
| Sandbox account | Member account with SCPs that explicitly deny EC2, CloudTrail, Config, GuardDuty, Security Hub, IAM alias, Control Tower, etc. | Cannot host the landing zone |
| Sandbox account root MFA | Disabled (`AccountMFAEnabled = 0`) | Not the project account; do not modify |

### Critical blocker

The CLI credentials belong to a **restricted member/sandbox account**, not the organization management account. Evidence:

- `organizations:DescribeOrganization` succeeds (member accounts may read org metadata).
- `organizations:ListRoots`, `ListAccounts`, `ListPolicies`, `ListOrganizationalUnitsForParent` are denied.
- `cloudtrail:DescribeTrails`, `config:DescribeConfigurationRecorders`, `guardduty:ListDetectors`, `securityhub:DescribeHub`, `ec2:DescribeVpcs`, `ec2:DescribeInstances` are denied by explicit SCPs.
- The account contains an `AccountFullAccessRole` that trusts `account-access.amazonaws.com` — an AWS-managed sandbox, not a landing-zone management account.

**Conclusion:** Part 1 (Organizations/OUs/accounts) and all cross-account work require credentials for management account `<MANAGEMENT_ACCOUNT_ID>`.

---

## 3. What the proposal requires

| Area | Requirement |
|---|---|
| Accounts | 7 total: Management + 6 members (Log Archive, Security Tooling, Shared Services, Production, Development, Sandbox) |
| OUs | Security, Infrastructure, Workloads, Sandbox |
| Identity | IAM Identity Center; 5 groups; permission sets; permission boundaries; cross-account roles; break-glass |
| Network | Per-account VPCs; public / private-app / private-data subnets; 2 AZs; single NAT in lab; no inbound SSH (Session Manager) |
| Logging | Organization CloudTrail → Log Archive S3; KMS; validation; 365-day retention; deny-delete |
| Detection | AWS Config recorder + aggregator; GuardDuty; Security Hub (FSBP); IAM Access Analyzer |
| Governance | SCPs; tag policy; budgets 50/80/100; IaC; Git review |
| Out of scope | Production apps, hybrid connectivity, full Control Tower, third-party SIEM |

---

## 4. Proposal vs master prompt — conflicts and resolutions

| # | Topic | Proposal | Master prompt | Recommended resolution |
|---|---|---|---|---|
| 1 | Account names | Security Tooling, Shared Services | Security, Infrastructure | Use proposal names; document mapping |
| 2 | Network | Per-account VPCs, 3 tiers, 2 AZs, non-overlapping CIDRs | One flat VPC 10.0.0.0/16, 2 public + 2 private subnets | Use the 3-tier design; name the Development VPC `ROWAD-Development-VPC`; CIDR 10.20.0.0/16 (avoids Shared Services 10.0.0.0/20) |
| 3 | SCPs | FR-09, deployment step 7 | Parts 5+ = conceptual only | Defer SCP implementation; document as future work. Inspect existing SCPs before creating accounts because root-level SCPs would be inherited |
| 4 | IAM groups | Cloud-Admins, Security-Team, Developers, Auditors, Finance | CloudAdmins, SecurityAnalysts, Developers, Auditors | Implement 5 proposal groups; map to prompt names |
| 5 | Tagging / dashboard / notifications | FR-10, FR-14, FR-15 | Tagging/dashboard are later parts; notifications not required | Apply tags via Terraform `default_tags`; defer tag policy and dashboard; optional SNS high-severity alerts |
| 6 | CloudTrail data events | Management events only | Optional, cost-sensitive | Management events only |
| 7 | Region | To be confirmed, e.g., eu-west-1 | Not specified | `us-east-1` (Identity Center already there); eu-west-1 if required |
| 8 | Config compliance | CIS conformance pack | Managed rules (S3 public, restricted SSH, encrypted volumes) | Managed rules only; cheaper and directly testable |
| 9 | Security Hub standards | CIS + FSBP | FSBP | FSBP only; CIS optional later |
| 10 | Root MFA | Required on every account | Required | Manual console step for each new account; verify with `iam:GetAccountSummary` |
| 11 | Account count | 7 total | 7 total (names differ) | Create 6 new members; keep the pre-existing AWS-managed sandbox outside the project scope |

---

## 5. Proposed architecture

### 5.1 Organization tree

```
Root
├── Management Account ............ Organizations, Identity Center, org trail, budgets
├── Security OU
│   ├── Log Archive ............... S3 + KMS, immutable centralized logs
│   └── Security Tooling .......... GuardDuty, Security Hub, Config aggregator, Access Analyzer, SNS
├── Infrastructure OU
│   └── Shared Services ........... Terraform state bucket, shared artifacts/endpoints
├── Workloads OU
│   ├── Production ................ VPC 10.10.0.0/16
│   └── Development ............... VPC 10.20.0.0/16 (primary Part 3 demonstration)
└── Sandbox OU
    └── Sandbox ................... VPC 10.30.0.0/16, single AZ, strict budget
```

The pre-existing AWS-managed sandbox account is **not** part of this tree. It is left untouched.

### 5.2 Account inventory

| Account | OU | Purpose | Administrative responsibility | Key services | Cost profile |
|---|---|---|---|---|---|
| Management | Root | Org, billing, Identity Center, org trail, budgets | Platform team | Organizations, IAM Identity Center, CloudTrail, Budgets | Low |
| Log Archive | Security | Immutable log storage | Security team (read); Terraform (write) | S3, KMS, bucket policies | Low |
| Security Tooling | Security | Delegated admin and findings aggregation | Security team | GuardDuty, Security Hub, Config aggregator, Access Analyzer, SNS | Medium |
| Shared Services | Infrastructure | Terraform state and shared artifacts | Platform team | S3, KMS | Low |
| Production | Workloads | Future production workloads | App team + platform | VPC, Config, GuardDuty | Low now |
| Development | Workloads | Dev/test; network demonstration | Developers + platform | VPC, Config, GuardDuty | Low |
| Sandbox | Sandbox | Experimentation and Config test bed | Developers | VPC (single AZ), Config, GuardDuty | Low |

### 5.3 Network plan (proposal design)

| Account | VPC name | VPC CIDR | Public subnets (AZ-a / AZ-b) | Private-app (AZ-a / AZ-b) | Private-data (AZ-a / AZ-b) | NAT |
|---|---|---|---|---|---|---|
| Shared Services | `ROWAD-Shared-Services-VPC` (not deployed) | 10.0.0.0/20 | 10.0.0.0/26, 10.0.0.64/26 | 10.0.1.0/24, 10.0.2.0/24 | — | No (lab) |
| Production | `ROWAD-Production-VPC` | 10.10.0.0/16 | 10.10.0.0/24, 10.10.1.0/24 | 10.10.10.0/24, 10.10.11.0/24 | 10.10.20.0/24, 10.10.21.0/24 | No (lab) |
| Development | `ROWAD-Development-VPC` | 10.20.0.0/16 | 10.20.0.0/24, 10.20.1.0/24 | 10.20.10.0/24, 10.20.11.0/24 | 10.20.20.0/24, 10.20.21.0/24 | No (lab) |
| Sandbox | `ROWAD-Sandbox-VPC` | 10.30.0.0/16 | 10.30.0.0/24 | 10.30.10.0/24 | 10.30.20.0/24 | No (lab) |

Design notes:

- No NAT Gateway by default: ~$33/month each. Use S3/DynamoDB gateway endpoints (free) and no private egress for the lab. Document NAT as a production upgrade.
- No inbound SSH/RDP. Administrative access via Systems Manager Session Manager where an instance is needed.
- Private-data subnets have only the local route.
- Flow Logs deliver to the Log Archive S3 bucket with a bucket policy scoped to the workload account IDs.
- The prompt's 10.0.0.0/16 would overlap Shared Services; the proposal's CIDR plan is used instead.

### 5.4 Logging and detection flow

```
All accounts/regions
  └── CloudTrail organization trail ──► Log Archive S3 (SSE-KMS, validation, deny-delete)

All VPCs
  └── VPC Flow Logs ───────────────────► Log Archive S3

All accounts
  └── AWS Config recorder ─────────────► Config aggregator (Security Tooling)
                                          └── compliance state + findings

GuardDuty (all accounts, delegated admin Security Tooling)
  └── findings ──► Security Hub (FSBP)
                    └── EventBridge (High/Critical) ──► SNS email (optional)

IAM Access Analyzer (organization external access)
  └── findings ──► Security Hub
```

---

## 6. Implementation roadmap

| Part | Scope | Status |
|---|---|---|
| Phase 0 | Access, tooling, org inventory, decisions | COMPLETE |
| Part 1 | Management account hardening, Organizations, 4 OUs, 6 accounts, budgets, billing visibility | DEPLOYED |
| Part 2 | Identity Center, 5 groups, 5 permission sets, policies, boundaries, cross-account roles, tests | DEPLOYED |
| Part 3 | VPCs in Dev/Prod/Sandbox, subnets, IGW, route tables, SGs, NACLs, Flow Logs, tests | DEPLOYED |
| Part 4 | Log Archive bucket/KMS, org CloudTrail, Config + rules + aggregator, GuardDuty, Security Hub, Access Analyzer, tests | DEPLOYED |
| Evidence | Screenshots, CLI transcripts, diagrams, docs, README | PARTIAL — CLI transcripts captured; screenshots pending |

Deferred (Parts 5+): SCP implementation, tag policy, compliance dashboard, break-glass SCP exclusions, advanced CloudWatch alarm suite, CI/CD pipeline.

### Suggested timeline

| Date | Work |
|---|---|
| 22 Nov | Resolve access; install Terraform/Git; inventory org/SCPs; approve Part 1 plan |
| 23 Nov | Part 1 apply; start root activation/MFA for 6 accounts |
| 24 Nov | Part 2 apply and access tests |
| 25–26 Nov | Part 3 network apply and validation |
| 27–28 Nov | Part 4 logging/detection apply and validation |
| 29–30 Nov | Evidence, diagrams, documentation, final checks |
| 1–4 Dec | Support Testing & QA phase with recorded evidence |

---

## 7. Terraform and repository design

```
secure-aws-landing-zone/
├── README.md
├── architecture/
│   ├── landing-zone.png
│   ├── network.png
│   └── security-monitoring.png
├── terraform/
│   ├── 00-bootstrap/          # Organization, OUs, accounts, state bucket
│   ├── 10-identity/           # IAM Identity Center
│   ├── 20-logging/            # Log Archive, KMS, organization trail
│   ├── 30-security/           # Config, GuardDuty, Security Hub, Access Analyzer
│   ├── 40-network/            # VPC baseline in workload accounts
│   └── modules/
│       ├── organization/
│       ├── identity-center/
│       ├── budgets/
│       ├── logging/
│       ├── security-tooling/
│       ├── network/
│       └── iam-baseline/
├── policies/
│   ├── iam/
│   ├── trust/
│   └── boundaries/
├── tests/
│   ├── part-1-tests.md
│   ├── part-2-tests.md
│   ├── part-3-tests.md
│   └── part-4-tests.md
├── screenshots/
├── documentation/
│   ├── architecture.md
│   ├── implementation.md
│   ├── security-controls.md
│   └── testing-results.md
└── .gitignore
```

### Execution model

1. **00-bootstrap** runs with management-account credentials. It creates OUs, member accounts, and (after the accounts exist) the state bucket in Shared Services. Account resources use `prevent_destroy`.
2. Later stages use provider aliases that assume `OrganizationAccountAccessRole` in each member account. Account IDs are passed through `terraform.tfvars` generated from bootstrap outputs.
3. Remote state: S3 bucket in Shared Services, SSE-KMS, versioning, Block Public Access, TLS-only policy, Terraform S3 native locking (`use_lockfile = true`, Terraform ≥ 1.10).
4. Every stage: `terraform fmt`, `validate`, `plan -out`, summary of changes and cost, explicit approval, then `apply`.
5. No `terraform destroy` on the organization or log archive without written approval.

---

## 8. Cost model (estimates, us-east-1)

| Service | Free tier / trial | Estimated monthly | Notes |
|---|---|---|---|
| Organizations, accounts, IAM Identity Center | Free | $0 | Accounts themselves are free |
| CloudTrail management events | One trail free | ~$0 | S3 storage separate |
| S3 (logs/state) | 5 GB free (12 months) | <$1 | Lifecycle to cheaper storage |
| KMS | — | ~$1/key | One key for logs |
| AWS Config | No free tier | ~$2–5 | Depends on resource count/changes; limit rules |
| GuardDuty | 30-day trial | ~$3–5 after | Volume-based |
| Security Hub CSPM | 30-day trial | ~$2–5 after | FSBP checks/findings |
| VPC Flow Logs | — | <$1 | Little traffic in lab |
| AWS Budgets | First 2 per account free | ~$0 | One budget per account |
| SNS email | 1,000 notifications free | $0 | Optional alerts |
| NAT Gateway | — | **~$33** | Disabled by default |
| Interface VPC endpoints | — | ~$7.30 each | Avoid; gateway endpoints free |
| Temporary EC2 t3.micro | 750 h free (12 months) | <$1 for hours | Used only for validation |
| **Baseline total** | | **~$10–20/month after trials** | ~$5 in first trial month |

**Actual decision:** a **$1/month** budget with alerts at 50/80/100 ACTUAL and 100 FORECASTED. The $10–20 estimate above is the pre-deployment design estimate; the live deployment showed **$0.00 actual** on 2–3 December 2026. The $1 budget is an alert threshold, not a cap. After the GuardDuty and Security Hub trials, the three Config rules are the main recurring cost (~$6/month at one evaluated account). To stay at zero after assessment, set `enable_config_rules = false` and disable GuardDuty/Security Hub.

Cost traps to avoid: NAT Gateway, interface endpoints, CloudTrail data events, CloudWatch Logs ingestion for Flow Logs, multiple Config rules across many accounts, long-running EC2.

---

## 9. Decisions required (resolved)

1. **Management account access** — confirmed; account `<MANAGEMENT_ACCOUNT_ID>` is the management account.
2. **Terraform authentication** — resolved with a temporary bootstrap IAM user and the `lz-deployer` CLI profile; the user was deleted on 3 December 2026.
3. **Primary Region** — `us-east-1`.
4. **Monthly budget** — **$1** with 50/80/100 alerts.
5. **Network design** — 3-tier VPCs.
6. **Tool installation** — Terraform and Git installed.
7. **Account root emails** — Gmail plus aliases.

Before creating accounts, the existing organization must be inventoried for:

- Existing OUs and accounts (avoid duplicates).
- SCPs attached at the root (they would be inherited by new accounts and could block the project).
- Existing trails, budgets, Identity Center assignments, and delegated administrators.
- Account quota (default 10; 7 project + 1 legacy sandbox = 8, likely within quota).

No resources will be created or modified until the Part 1 plan is reviewed and approved.
