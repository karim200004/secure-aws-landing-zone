# Part 4b — Security services and monitoring

Creates the organization-wide detection baseline: AWS Config, GuardDuty, Security Hub, IAM Access Analyzer, and the CloudWatch alarms that watch the organization trail.

## What it creates

| Resource | Account | Notes |
|---|---|---|
| Config recorder, delivery channel, IAM role | All 7 | `modules/config-baseline`, one instance per account |
| Config organization aggregator | Security Tooling | Aggregates configuration and compliance data |
| 3 organization Config rules | Management | Evaluated in Security Tooling only (cost guardrail) |
| GuardDuty delegated administrator | Management | Designates Security Tooling |
| GuardDuty detector | Security Tooling | 6-hour finding publishing |
| GuardDuty organization configuration | Security Tooling | Auto-enables all member accounts |
| Security Hub delegated administrator | Management | Designates Security Tooling |
| Security Hub account + FSBP | Security Tooling | FSBP v1.0.0 |
| Security Hub organization configuration | Security Tooling | Auto-enable disabled for cost control |
| Security Hub finding aggregator | Security Tooling | All Regions |
| IAM Access Analyzer delegated administrator | Management | Designates Security Tooling |
| Organization Access Analyzer | Security Tooling | External-access findings |
| SNS alert topic + optional email | Security Tooling | Cross-account alarm target |
| EventBridge rule | Security Tooling | HIGH/CRITICAL Security Hub findings to SNS |
| 6 metric filters + 6 alarms | Management | Root, MFA, IAM, SCP, Config, unauthorized API |

## Delegated administration

| Service | Delegated administrator | Notes |
|---|---|---|
| GuardDuty | Security Tooling | Member accounts auto-enabled |
| Security Hub | Security Tooling | FSBP runs in the administrator account |
| IAM Access Analyzer | Security Tooling | Organization analyzer |
| AWS Config | Security Tooling (aggregator) | Recorders run in every account |

The management account keeps the organization trail and the CloudWatch alarms. Alarms publish to the SNS topic in Security Tooling through a cross-account topic policy.

## Cost guardrails

This is the most expensive part of the project. The defaults are deliberately narrow.

| Item | Default | Monthly estimate |
|---|---|---|
| Config recorders in 7 accounts | Enabled | ~$1–3 at lab scale |
| Config rules | 3 rules × Security Tooling only | ~$6 |
| Config rules if expanded org-wide | 3 rules × 7 accounts | ~$42 |
| GuardDuty | All member accounts, foundational detection | Free trial, then usage-based |
| Security Hub FSBP | Security Tooling only | Free trial, then per check |
| Security Hub if auto-enabled org-wide | 7 accounts | Can exceed the budget |
| CloudWatch custom metrics | 6 | ~$1.80 |
| CloudWatch alarms | 6 | ~$0.60 |
| CloudWatch Logs ingestion | Trail copy, 90-day retention | < $1 |
| SNS email + EventBridge | AWS events | ~$0 |
| **Actual at deployment** | Day of deployment | **$0.00** |

The organization budget is **$1/month** with alerts at 50/80/100. That is an alert threshold, not a hard cap: once the GuardDuty and Security Hub trials end, the three Config rules alone are billed at about **$2 per rule per evaluated account**, roughly **$6/month** because they are scoped to Security Tooling. The budget alerts will therefore fire. To stay at zero cost after the assessment, set `enable_config_rules = false`, or delete the three organization rules, and disable GuardDuty/Security Hub. Enable Security Hub auto-enrollment or remove the Config rule exclusions only after reviewing the cost impact.

## Prerequisites

1. Part 1 applied: organization, OUs, accounts, service access principals.
2. Part 4a applied: log archive bucket, KMS key, organization trail, CloudWatch log group.
3. The caller can assume `OrganizationAccountAccessRole` in every member account.
4. The management account is the Organizations management account.
5. If GuardDuty, Security Hub, or Access Analyzer already has a delegated administrator, import or remove the existing designation before applying.

## Inputs

Copy `terraform.tfvars.example` to `terraform.tfvars` and fill in:

- `account_ids` from `terraform/00-bootstrap` outputs
- `log_bucket_name` and `log_kms_key_arn` from `terraform/20-logging` outputs
- `cloudtrail_log_group_name` (default matches Part 4a)
- `alarm_email` (optional)
- `enable_config_rules` (default `true`)

## Commands

```powershell
cd terraform/30-security
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in account IDs, bucket name, and KMS key ARN
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part4b.tfplan
```

Expected plan (approximate):

- 42 resources from the 7 Config baseline modules
- 3 Config aggregator resources
- 3 organization Config rules
- 3 GuardDuty resources
- 5 Security Hub resources
- 2 Access Analyzer resources
- 3 SNS resources (subscription only if `alarm_email` is set)
- 2 EventBridge resources
- 6 metric filters, 6 alarms (no dashboard; Part 7)

## Deployment status

This stack is **deployed and verified** in the management account (2 December 2026): 3 organization Config rules, 7 Config recorders, the organization aggregator, GuardDuty ENABLED, Security Hub FSBP READY, Access Analyzer ACTIVE, and 6 alarms. `terraform plan` reports no drift.

## Known gaps and expansion path

- **Security Hub is not auto-enabled in member accounts.** This avoids per-account check charges. Set `auto_enable = true` and `auto_enable_standards = "DEFAULT"` after a budget review.
- **Config rules are scoped to Security Tooling.** Remove `excluded_accounts` to evaluate every account. Budget approximately $42/month for the three rules before doing so.
- **CIS conformance pack is not deployed.** The project decision is FSBP plus managed rules instead of the CIS pack. Add a conformance pack only after a cost review.
- **GuardDuty S3/EKS protection is not enabled.** These features have additional charges. Add `aws_guardduty_detector_feature` resources when the workload requires them.
- **Member-account root MFA is manual.** AWS has no API to enable root MFA. The `ROOT_ACCOUNT_MFA_ENABLED` Config rule is intentionally not included until every root user is enrolled.
- **CloudTrail data events are disabled.** Enable them only for specific buckets or functions with a known event volume.
- **SNS email subscription requires confirmation.** The subscriber must click the confirmation link before alarms are delivered.
- **Cross-account SNS publishing must be tested in a real account.** The topic policy allows the management account to publish; confirm the alarm action in the console during the testing phase.
