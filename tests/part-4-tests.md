# Part 4 — Test Plan and Evidence

**Scope:** Central logging (4a) and security services/monitoring (4b): Log Archive, KMS, organization trail, Config, GuardDuty, Security Hub, Access Analyzer, alarms.

**Status:** LIVE — 4a and 4b deployed and verified on 2 December 2026.

**Live result:** P4-01 through P4-09, P4-12 through P4-23, P4-25, and P4-30 passed. CloudTrail is logging and delivering under `AWSLogs/o-2qxrshsc7f/`; both trail records and `CloudTrail-Digest` objects are present; log-file validation is enabled. Config history objects are present; the organization aggregator exists; FSBP is READY; GuardDuty is ENABLED; the organization analyzer is ACTIVE; 6 alarms exist. P4-10 and P4-11 passed as negative tests (explicit deny on delete; anonymous GET denied). P4-24 (sample findings), P4-26 (external-access bucket), P4-27 (unauthorized API alarm), and P4-28 (SNS confirmation) are manual follow-ups. P4-29 is out of scope because dashboards belong to Part 7.

## 4a — Logging

| ID | Test | How to verify | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|
| P4-01 | 4a formatting | `terraform fmt -check` in `terraform/20-logging` | No output | Clean | Terminal transcript | PASS |
| P4-02 | 4a validity | `terraform validate` | `Success! The configuration is valid.` | Valid | Terminal transcript | PASS |
| P4-03 | Bucket controls | Console / `get-bucket-*` | Versioning, SSE-KMS, Block Public Access, BucketOwnerEnforced | Enabled | `tests/evidence/part4/` | PASS |
| P4-04 | Bucket policy | `get-bucket-policy` | TLS-only, deny delete, CloudTrail, Flow Logs, Config statements | Present | `tests/evidence/part4/` | PASS |
| P4-05 | Lifecycle | `get-bucket-lifecycle-configuration` | Standard-IA 90d, Glacier 180d, expire 365d | Configured | `tests/evidence/part4/` | PASS |
| P4-06 | Trail configuration | `describe-trails` | Organization trail, multi-region, validation, management events, CloudWatch copy | All true | `tests/evidence/part4/` | PASS |
| P4-07 | Trail delivers to S3 | List the Log Archive bucket | `AWSLogs/<org-id>/<account>/CloudTrail/` objects | Objects present; ~600 objects total | `tests/evidence/part4/` | PASS |
| P4-08 | Log file validation | `describe-trails`; list `CloudTrail-Digest/` | `LogFileValidationEnabled: true` and digest files present | True; digest objects present | `tests/evidence/part4/` | PASS |
| P4-09 | CloudWatch Logs receives events | `describe-log-streams` on `/aws/cloudtrail/lz-org-trail` | Recent streams per account | Streams present | `tests/evidence/part4/` | PASS |
| P4-10 | Delete is denied | `aws s3api delete-object` as an admin | `AccessDenied` | `AccessDenied` — explicit deny in resource policy | `tests/evidence/part4/` | PASS |
| P4-11 | TLS-only / no public read | `aws s3api get-object --no-sign-request` | Denied | `AccessDenied` | `tests/evidence/part4/` | PASS |

## 4b — Security services and monitoring

| ID | Test | How to verify | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|
| P4-12 | 4b formatting | `terraform fmt -check` in `terraform/30-security` | No output | Clean | Terminal transcript | PASS |
| P4-13 | 4b validity | `terraform validate` | `Success! The configuration is valid.` | Valid | Terminal transcript | PASS |
| P4-14 | Config recorders | `aws configservice describe-configuration-recorders` per account | `lz-config-recorder` enabled in all 7 | Enabled in 7 | `tests/evidence/part4/` | PASS |
| P4-15 | Config aggregator | `describe-configuration-aggregators` | `lz-org-aggregator` in Security Tooling | Organization aggregator, all regions | `tests/evidence/part4/` | PASS |
| P4-16 | Config rules | `describe-organization-config-rules` | 3 rules in the management account | 3 rules present | `tests/evidence/part4/` | PASS |
| P4-17 | GuardDuty | `get-detector`; delegated admin | Security Tooling is delegated admin; detector enabled; auto-enable ALL | ENABLED, six-hour publishing | `tests/evidence/part4/` | PASS |
| P4-18 | Security Hub | `get-enabled-standards` | Security Tooling is delegated admin; FSBP subscribed; ALL_REGIONS aggregator; auto-enable off | FSBP READY | `tests/evidence/part4/` | PASS |
| P4-19 | Access Analyzer | `list-analyzers` | Delegated admin + organization analyzer | `lz-org-analyzer` ACTIVE | `tests/evidence/part4/` | PASS |
| P4-20 | Alarms | `describe-alarms` | 6 metric filters, 6 alarms (no dashboard; Part 7) | 6 alarms | `tests/evidence/part4/` | PASS |
| P4-21 | SNS and EventBridge | `list-topics`; `list-rules` | Topic, topic policy, HIGH/CRITICAL rule | Present | `tests/evidence/part4/` | PASS |
| P4-22 | Config snapshots | Check the Log Archive bucket | `AWSLogs/<account>/Config/` objects | Objects present | `tests/evidence/part4/` | PASS |
| P4-23 | Aggregator data | Config console → Aggregators | All 7 accounts appear | Aggregator exists; source data populates over time | `tests/evidence/part4/` | PARTIAL |
| P4-24 | GuardDuty sample finding | `aws guardduty create-sample-findings` in Security Tooling | Finding appears; Security Hub receives it | Not run | — | NOT RUN |
| P4-25 | Security Hub FSBP | Security Hub → Findings | FSBP controls evaluate; findings visible | FSBP READY | `tests/evidence/part4/` | PASS |
| P4-26 | Access Analyzer finding | Create a temporary external-access bucket policy in Sandbox | Analyzer reports the bucket; remove the policy afterwards | Not run | — | NOT RUN |
| P4-27 | Unauthorized API alarm | Make a controlled unauthorized call in a test account | `lz-unauthorized-api-calls` alarm fires; SNS email arrives | Not run | — | NOT RUN |
| P4-28 | SNS confirmation | Check the subscriber inbox | Confirmation link clicked; subscription confirmed | Subscription is `PendingConfirmation` | — | BLOCKED |
| P4-29 | Dashboard (out of scope) | Not deployed — Part 7 | N/A | N/A | Removed from Part 4 | N/A |
| P4-30 | Cost within budget | AWS Budgets | Month-to-date below $1; no NAT or data-event charges | $0.00 actual; $1 budget | `tests/evidence/part4/` | PASS |

## Evidence to capture

- `screenshots/part4-01-bucket.png` — bucket properties and policy
- `screenshots/part4-02-trail.png` — trail configuration and status
- `screenshots/part4-03-config.png` — recorder, aggregator, rules
- `screenshots/part4-04-guardduty.png` — detector and delegated admin
- `screenshots/part4-05-securityhub.png` — FSBP and findings
- `screenshots/part4-06-analyzer.png` — organization analyzer finding
- `screenshots/part4-07-alarm.png` — alarm in ALARM state and SNS email
- CLI transcripts saved under `tests/evidence/part4/`

## Notes

- **Do not sign in as root to test the root-usage alarm.** Verify the metric filter pattern statically and use a tabletop walkthrough. Root sign-in is reserved for break-glass.
- Test the unauthorized-API alarm with a controlled call from a test identity, not from the root user.
- GuardDuty sample findings are safe and do not indicate a real compromise. Delete them after capturing evidence.
- The Access Analyzer test must use a non-production bucket with no real data, and the external-access policy must be removed immediately after the finding is captured.
- Security Hub and GuardDuty have 30-day free trials per account. Capture cost evidence before and after the trial.
- CloudTrail data events are disabled. Confirm that no data-event charges appear in Cost Explorer.
- The SNS email subscription must be confirmed from the subscriber inbox before alarm notifications can be delivered.
