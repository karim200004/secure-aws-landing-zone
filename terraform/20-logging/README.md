# Part 4a — Central logging

Creates the Log Archive bucket, its KMS key, and the organization CloudTrail trail.

## What it creates

| Resource | Account | Controls |
|---|---|---|
| KMS key + alias | Log Archive | Rotation, 30-day deletion window, scoped key policy |
| S3 log archive bucket | Log Archive | Versioning, SSE-KMS, Block Public Access, BucketOwnerEnforced |
| Bucket policy | Log Archive | TLS-only, deny delete, CloudTrail write, Flow Logs write, Config write |
| Lifecycle rule | Log Archive | Standard-IA after 90 days, Glacier after 180, expire after 365 |
| Organization trail | Management | Multi-region, log file validation, management events only, CloudWatch Logs copy |
| CloudWatch log group + role | Management | 90-day retention, least-privilege trail write role |

## Why these controls

- **Central account.** Logs live in a dedicated account so a compromised workload account cannot delete its own audit trail.
- **SSE-KMS.** The key policy allows CloudTrail and Flow Logs to write, and the management account to create grants. No other account can decrypt.
- **Deny delete.** The bucket policy denies `s3:DeleteObject`, `s3:DeleteObjectVersion`, and `s3:DeleteBucket` for every principal. Lifecycle expiration is service-side and still works.
- **TLS-only.** Any request with `aws:SecureTransport = false` is denied.
- **Management events only.** Data events are charged per event and are not required by the design.
- **Log file validation.** Detects tampering with delivered log files.
- **CloudWatch Logs copy.** The trail also delivers to a 90-day log group so Part 4b can run metric filters and alarms. The S3 copy remains the authoritative, long-term record.
- **Config delivery.** The bucket and key policies allow the `lz-config-recorder` role that Part 4b creates in every account. Config writes under `AWSLogs/<account>/Config/`.

## Retention

Objects expire after 365 days. Noncurrent versions expire after 90 days. This matches the design's one-year retention requirement and keeps storage cost low.

## Prerequisites

1. Part 1 applied: the Log Archive and Management accounts exist.
2. The caller can assume `OrganizationAccountAccessRole` in the Log Archive account.
3. `cloudtrail.amazonaws.com` and `config.amazonaws.com` trusted access are enabled in Organizations (Part 1).
4. A globally unique bucket name is chosen.
5. Apply this stack before `30-security`. The bucket policy references the `lz-config-recorder` roles that `30-security` creates, but the roles can be created afterwards because IAM policies may name principals that do not exist yet.

## Commands

```powershell
cd terraform/20-logging
Copy-Item terraform.tfvars.example terraform.tfvars
# Fill in account IDs and the bucket name
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part4a.tfplan
```

Expected plan:

- 1 KMS key, 1 alias
- 1 S3 bucket, versioning, encryption, public access block, ownership controls, lifecycle, policy
- 1 CloudWatch log group, 1 IAM role, 1 role policy
- 1 organization CloudTrail trail

## Outputs used by later stacks

| Output | Consumer |
|---|---|
| `log_archive_bucket_arn` | Part 3 Flow Logs, Part 4b Config |
| `log_archive_kms_key_arn` | Part 4b Config, key rotation checks |
| `organization_trail_arn` | Audit evidence, Security Hub findings |
| `cloudtrail_log_group_name` | Part 4b metric filters and alarms |
| `cloudtrail_log_group_arn` | Documentation and evidence |

## Deployment status

This stack is **deployed and verified** (2 December 2026): the Log Archive bucket, KMS key, organization trail, and CloudWatch Logs copy are live. CloudTrail records and digest files are delivered under `AWSLogs/o-2qxrshsc7f/`. `terraform plan` reports no drift.

## Cost

| Item | Monthly |
|---|---|
| CloudTrail management events (one trail) | $0 |
| S3 storage (small lab volume) | < $1 |
| KMS key | ~$1 |
| CloudWatch Logs ingestion (small lab volume) | < $1 |
| CloudWatch Logs storage (90 days) | < $1 |
| Lifecycle transitions | negligible |
| CloudTrail data events | **$0** (disabled) |

## Security notes

- The bucket is not a general-purpose data store. Only CloudTrail, Flow Logs, and Config write to it.
- Do not grant `s3:DeleteObject` to any role. If a break-glass deletion is ever required, change the bucket policy through a reviewed Terraform change.
- The KMS key policy allows the Log Archive account root full control. Protect that account with MFA and restricted access.
- The CloudWatch Logs group uses CloudWatch Logs default encryption to avoid a second KMS key. Switch it to a customer-managed key in a production deployment.
- The `lz-config-recorder` role is created in every account by Part 4b. The bucket and key policies allow that exact role name, so renaming the role requires updating both stacks.
