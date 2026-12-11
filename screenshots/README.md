# Screenshots checklist

Capture these console screens for the Testing & QA submission. The filenames match the evidence lists in `tests/part-*-tests.md`.

## Part 1 — Organization

- [ ] `part1-01-organizations.png` — Organizations → AWS accounts (7 accounts, ROWAD-* names)
- [ ] `part1-02-ous.png` — OU tree with 4 OUs
- [ ] `part1-03-account-detail.png` — one member account showing its OU and ACTIVE status
- [ ] `part1-04-budget.png` — `lz-org-monthly`, $1, alerts at 50/80/100
- [ ] `part1-05-root-mfa.png` — management root MFA enabled

## Part 2 — Identity Center

- [ ] `part2-01-groups.png` — 5 groups
- [ ] `part2-02-permission-sets.png` — 5 permission sets with session durations
- [ ] `part2-03-assignments.png` — account assignments (24 total)
- [ ] `part2-04-mfa.png` — Identity Center MFA setting

## Part 3 — Network

- [ ] `part3-01-vpc.png` — `ROWAD-Production-VPC` and CIDR
- [ ] `part3-02-subnets.png` — public / app / data tiers
- [ ] `part3-03-route-tables.png` — public route to IGW; private tables without a default route
- [ ] `part3-04-security-groups.png` — web, app, data rules
- [ ] `part3-05-flow-logs.png` — Flow Log ACTIVE

## Part 4 — Logging and security

- [ ] `part4-01-bucket.png` — Log Archive bucket properties and policy
- [ ] `part4-02-trail.png` — `lz-org-trail` configuration and status
- [ ] `part4-03-config.png` — recorder, aggregator, 3 rules
- [ ] `part4-04-guardduty.png` — detector ENABLED and delegated admin
- [ ] `part4-05-securityhub.png` — FSBP READY
- [ ] `part4-06-analyzer.png` — `lz-org-analyzer` ACTIVE
- [ ] `part4-07-alarm.png` — an alarm (root usage or IAM policy changes) and the SNS email

## Notes

- Use the region selector `us-east-1` for every screen.
- For member-account screens, sign in with the corresponding account ID and root/SSO credentials.
- Redact email addresses and access keys before adding images to a report.
- CLI transcripts already exist under `tests/evidence/part1..4/`.
