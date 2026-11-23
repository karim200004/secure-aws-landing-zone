# Part 1 — Test Plan and Evidence

**Scope:** AWS Organizations, OUs, member accounts, root security, budgets, billing visibility.

**Status:** NOT STARTED — populated after the Part 1 apply.

| ID | Test | How to verify | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|
| P1-01 | Management root MFA enabled | `aws iam get-account-summary --query "SummaryMap.AccountMFAEnabled"` | `1` | | | NOT STARTED |
| P1-02 | No management root access keys | `aws iam get-account-summary --query "SummaryMap.AccountAccessKeysPresent"` | `0` | | | NOT STARTED |
| P1-03 | Organization exists with All Features | `aws organizations describe-organization` | `FeatureSet: ALL` | | | NOT STARTED |
| P1-04 | Four OUs exist | `aws organizations list-organizational-units-for-parent --parent-id <ROOT_ID>` | Security, Infrastructure, Workloads, Sandbox | | | NOT STARTED |
| P1-05 | Six member accounts exist | `aws organizations list-accounts` | Six `lz-*` accounts, all `ACTIVE` | | | NOT STARTED |
| P1-06 | Accounts are in the correct OUs | `aws organizations list-accounts-for-parent --parent-id <OU_ID>` per OU | Matches the account inventory | | | NOT STARTED |
| P1-07 | Organization budget exists | `aws budgets describe-budgets --account-id <MGMT_ID>` | `lz-org-monthly`, $20 | | | NOT STARTED |
| P1-08 | Budget alerts at 50/80/100 | `aws budgets describe-notifications-for-budget ...` | Three ACTUAL + one FORECASTED | | | NOT STARTED |
| P1-09 | Member root MFA enabled | Assume `OrganizationAccountAccessRole`, then `iam get-account-summary` | `AccountMFAEnabled: 1` in all six | | | NOT STARTED |
| P1-10 | No member root access keys | Same as P1-09 | `AccountAccessKeysPresent: 0` in all six | | | NOT STARTED |
| P1-11 | Billing visibility enabled | Cost Explorer console / `aws ce get-cost-and-usage` | Returns cost data, no subscription error | | | NOT STARTED |
| P1-12 | Account quota sufficient | `aws service-quotas get-service-quota --service-code organizations --quota-code L-E619E033` | At least 10 | | | NOT STARTED |

## Evidence to capture

- `screenshots/part1-01-organizations.png` — Organizations → AWS accounts
- `screenshots/part1-02-ous.png` — OU tree
- `screenshots/part1-03-account-detail.png` — one account showing OU and status
- `screenshots/part1-04-budget.png` — budget amount and alerts
- `screenshots/part1-05-root-mfa.png` — root MFA enabled (account menu → Security credentials)
- CLI transcripts saved under `tests/evidence/part1/`

## Notes

- Root MFA cannot be enabled via API; it is a manual console test.
- Budget notification delivery is verified by inspecting the budget configuration; do not wait for a real overspend.
- Account closure is not tested; it is destructive and out of scope.
