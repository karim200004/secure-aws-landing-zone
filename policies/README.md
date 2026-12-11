# Policies

Parts 1–4 of this project use **AWS managed policies** and service-linked roles only. No custom IAM policies, permission boundaries, or SCPs are deployed.

| Policy type | Status | Where |
|---|---|---|
| AWS managed policies | Deployed | Identity Center permission sets (7 attachments) |
| Service-linked roles | Created by AWS | Config, GuardDuty, Security Hub, Access Analyzer, CloudTrail/CloudWatch |
| Custom IAM policies | None | — |
| Permission boundaries | Deferred | Part 5 automation |
| Service control policies (SCPs) | Deferred | Part 5 (no SCPs are created; `SERVICE_CONTROL_POLICY` is enabled at the root) |

## Identity Center permission sets

| Permission set | Session | AWS managed policies |
|---|---|---|
| `LZ-Admin` | 4 h | `AdministratorAccess` |
| `LZ-SecurityAudit` | 8 h | `SecurityAudit`, `ViewOnlyAccess` |
| `LZ-Developer` | 8 h | `PowerUserAccess` |
| `LZ-Auditor` | 8 h | `ReadOnlyAccess`, `SecurityAudit` |
| `LZ-Finance` | 8 h | `AWSBillingReadOnlyAccess` |

## Why boundaries are deferred

A permission boundary must exist in every target account before it can be attached to a role or user. That cross-account rollout, together with SCPs and tag policies, belongs to Parts 5+ and is out of scope for this deliverable.
