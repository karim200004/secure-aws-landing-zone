# Part 1 — Test Plan and Evidence

**Scope:** AWS Organizations, OUs, member accounts, root security, budgets, billing visibility.

**Status:** LIVE — deployed and verified on 2 December 2026.

**Live result:** P1-01 through P1-08, P1-10, P1-11, and P1-12 passed. The organization is `o-2qxrshsc7f` with `FeatureSet: ALL`, 4 OUs, and 7 ACTIVE accounts (management + 6 members). The budget is **$1** with alerts at 50/80/100 ACTUAL and 100 FORECASTED. Cost Explorer returns data at **$0.00**.

**Known gap — P1-09:** member-account root MFA is **not enabled** (`AccountMFAEnabled: 0` in all six). Root MFA cannot be enabled through Terraform or the IAM API; it requires signing in to each account's root user in the console. This is a manual follow-up for the owner. Management-account root MFA **is** enabled.

| ID | Test | How to verify | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|
| P1-01 | Management root MFA enabled | `aws iam get-account-summary --query "SummaryMap.AccountMFAEnabled"` | `1` | `1` | `tests/evidence/part1/` | PASS |
| P1-02 | No management root access keys | `aws iam get-account-summary --query "SummaryMap.AccountAccessKeysPresent"` | `0` | `0` | `tests/evidence/part1/` | PASS |
| P1-03 | Organization exists with All Features | `aws organizations describe-organization` | `FeatureSet: ALL` | `ALL`, `o-2qxrshsc7f` | `tests/evidence/part1/` | PASS |
| P1-04 | Four OUs exist | `aws organizations list-organizational-units-for-parent --parent-id <ROOT_ID>` | Security, Infrastructure, Workloads, Sandbox | All four | `tests/evidence/part1/` | PASS |
| P1-05 | Six member accounts exist | `aws organizations list-accounts` | Six `ROWAD-*` accounts, all `ACTIVE` | 6 members + management, all ACTIVE | `tests/evidence/part1/` | PASS |
| P1-06 | Accounts are in the correct OUs | `aws organizations list-accounts-for-parent --parent-id <OU_ID>` per OU | Matches the account inventory | Security: log-archive, security-tooling; Infrastructure: shared-services; Workloads: dev, prod; Sandbox: sandbox | `tests/evidence/part1/` | PASS |
| P1-07 | Organization budget exists | `aws budgets describe-budgets --account-id <MGMT_ID>` | `lz-org-monthly`, $1 | `$1`, actual `$0.00` | `tests/evidence/part1/` | PASS |
| P1-08 | Budget alerts at 50/80/100 | `aws budgets describe-notifications-for-budget ...` | Three ACTUAL + one FORECASTED | 50/80/100 ACTUAL + 100 FORECASTED | `tests/evidence/part1/` | PASS |
| P1-09 | Member root MFA enabled | Assume `OrganizationAccountAccessRole`, then `iam get-account-summary` | `AccountMFAEnabled: 1` in all six | `0` in all six — manual console step required | — | OPEN (manual) |
| P1-10 | No member root access keys | Same as P1-09 | `AccountAccessKeysPresent: 0` in all six | `0` in all six | `tests/evidence/part1/` | PASS |
| P1-11 | Billing visibility enabled | `aws ce get-cost-and-usage` | Returns cost data, no subscription error | Returns $0.00 for 1–2 Dec | `tests/evidence/part1/` | PASS |
| P1-12 | Account quota sufficient | `aws service-quotas get-service-quota --service-code organizations --quota-code L-E619E033` | At least 10 | 10 | `tests/evidence/part1/` | PASS |

## Evidence to capture

- `screenshots/part1-01-organizations.png` — Organizations → AWS accounts
- `screenshots/part1-02-ous.png` — OU tree
- `screenshots/part1-03-account-detail.png` — one account showing OU and status
- `screenshots/part1-04-budget.png` — budget amount and alerts
- `screenshots/part1-05-root-mfa.png` — root MFA enabled (account menu → Security credentials)
- CLI transcripts saved under `tests/evidence/part1/`

## Notes

- Root MFA cannot be enabled via API; it is a manual console test. Management root MFA is enabled; member roots still need it.
- Budget notification delivery is verified by inspecting the budget configuration; do not wait for a real overspend.
- Account closure is not tested; it is destructive and out of scope.
- `root_mfa_confirmed = true` is set in `terraform.tfvars` after enabling and verifying management root MFA; the `terraform_data.root_mfa_gate` resource enforces that acknowledgement.
