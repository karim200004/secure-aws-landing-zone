# Part 2 — Test Plan and Evidence

**Scope:** IAM Identity Center groups, permission sets, account assignments, and least-privilege boundaries.

**Status:** LIVE — 5 groups, 5 permission sets, 7 managed-policy attachments, and 24 account assignments verified on 2 December 2026.

**Live result:** P2-01 through P2-12 passed. The instance is `ssoins-72234e485e3aab2f` with identity store `d-906669f982`. P2-13 through P2-16 require an interactive Identity Center user sign-in; no human test user was created, so those negative tests are documented as manual follow-ups. The temporary `lz-bootstrap-admin` IAM user was deleted on 3 December 2026; no IAM users remain in any account.

| ID | Test | How to verify | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|
| P2-01 | Formatting | `terraform fmt -check` in `terraform/10-identity` | No output | Clean | Terminal transcript | PASS |
| P2-02 | Configuration validity | `terraform validate` | `Success! The configuration is valid.` | Valid | Terminal transcript | PASS |
| P2-03 | Identity Center instance exists | `aws sso-admin list-instances` | One instance | `ssoins-72234e485e3aab2f` | `tests/evidence/part2/` | PASS |
| P2-04 | Five groups exist | `aws identitystore list-groups --identity-store-id <STORE_ID>` | Cloud-Admins, Security-Team, Developers, Auditors, Finance | All five | `tests/evidence/part2/` | PASS |
| P2-05 | Five permission sets exist | `aws sso-admin list-permission-sets --instance-arn <INSTANCE_ARN>` | LZ-Admin, LZ-SecurityAudit, LZ-Developer, LZ-Auditor, LZ-Finance | All five (Admin 4h; others 8h) | `tests/evidence/part2/` | PASS |
| P2-06 | Managed policies attached | `aws sso-admin list-managed-policies-in-permission-set` per set | 7 attachments total | 7 | `tests/evidence/part2/` | PASS |
| P2-07 | Assignment count | Iterate `list-account-assignments` per account and set | 24 assignments | 24 | `tests/evidence/part2/` | PASS |
| P2-08 | Developers are limited | List assignments for `LZ-Developer` | Development and Sandbox only | Dev + Sandbox (1 each) | `tests/evidence/part2/` | PASS |
| P2-09 | Finance is limited | List assignments for `LZ-Finance` | Management only | Management (1) | `tests/evidence/part2/` | PASS |
| P2-10 | Security separation | List assignments for Security-Team | Admin in Security Tooling; audit in the other six | Admin covers all 7 (Security Tooling has 2); SecurityAudit covers the other six | `tests/evidence/part2/` | PASS |
| P2-11 | Auditors are read-only | List assignments for `LZ-Auditor` | All 7 accounts, ReadOnlyAccess + SecurityAudit | All 7 | `tests/evidence/part2/` | PASS |
| P2-12 | No human IAM users | `aws iam list-users` in each account | No IAM users | None in any account (bootstrap user deleted 3 Dec 2026) | `tests/evidence/part2/` | PASS |
| P2-13 | MFA is required | Identity Center console → Settings → Authentication | MFA required for sign-in | Not verifiable via API; console check pending | — | MANUAL |
| P2-14 | CloudTrail attribution | Sign in as a test user, then search CloudTrail for the role session | Role session name matches the user | Not run (no test user) | — | NOT RUN |
| P2-15 | Negative test: Developer cannot reach Production | Sign in as a Developer and open Production | Access denied / no assignment | Not run (no test user) | — | NOT RUN |
| P2-16 | Negative test: Finance cannot browse workloads | Sign in as Finance and open Development | Access denied / no assignment | Not run (no test user) | — | NOT RUN |

## Evidence to capture

- `screenshots/part2-01-groups.png` — Identity Center groups
- `screenshots/part2-02-permission-sets.png` — permission sets and session durations
- `screenshots/part2-03-assignments.png` — account assignments
- `screenshots/part2-04-mfa.png` — MFA requirement
- CLI transcripts saved under `tests/evidence/part2/`

## Notes

- Identity Center is free. There is no cost evidence to capture.
- Permission boundaries are documented but not deployed. They require a boundary policy in every target account, which belongs to Part 5 automation.
- Do not use the root user for any test. Use a dedicated test identity with the smallest permission set that can perform the check.
- The temporary `lz-bootstrap-admin` IAM user was an accepted exception and was deleted on 3 December 2026.
