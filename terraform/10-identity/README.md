# Part 2 — IAM Identity Center

Creates the five Identity Center groups, five permission sets, and the account assignments for the landing zone.

## Groups and access

| Group | Permission set | Accounts |
|---|---|---|
| `Cloud-Admins` | `LZ-Admin` (AdministratorAccess) | All 7 |
| `Security-Team` | `LZ-Admin` | Security Tooling only |
| `Security-Team` | `LZ-SecurityAudit` (SecurityAudit + ViewOnlyAccess) | All other accounts |
| `Developers` | `LZ-Developer` (PowerUserAccess) | Development, Sandbox |
| `Auditors` | `LZ-Auditor` (ReadOnlyAccess + SecurityAudit) | All 7 |
| `Finance` | `LZ-Finance` (AWSBillingReadOnlyAccess) | Management only |

Session durations: 4 hours for `LZ-Admin`, 8 hours for the rest.

## Why these choices

- **No human IAM users.** Access is federated through Identity Center. The temporary `lz-bootstrap` user used by Terraform was deleted on 3 December 2026.
- **Least privilege by group.** Developers cannot reach Production. Finance sees billing only. Security has admin only in Security Tooling, where response actions happen.
- **Break-glass.** `Cloud-Admins` is the emergency path. It should be protected by MFA and reviewed after every use.
- **No permission boundaries in code.** Permission sets support a permissions boundary, but the boundary policy must exist in every target account. Deploying that policy consistently needs a StackSet, which belongs to Part 5 automation. The design is documented in `documentation/part-2-identity.md`.

## Prerequisites

1. Part 1 applied: organization, OUs, and six member accounts exist.
2. Identity Center is enabled in the management account, Region `us-east-1`.
3. The caller can call `sso-admin`, `identitystore`, and `organizations` APIs.
4. You have the instance ARN and identity store ID:

```powershell
aws sso-admin list-instances `
  --query "Instances[0].{Arn:InstanceArn,Store:IdentityStoreId}" `
  --output table
```

## Inputs

Copy `terraform.tfvars.example` to `terraform.tfvars` and fill in:

- `instance_arn`
- `identity_store_id`
- `account_ids` (from `terraform/00-bootstrap` outputs)

## Commands

```powershell
cd terraform/10-identity
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part2.tfplan
```

Review the plan. It should show:

- 5 groups
- 5 permission sets
- 7 managed policy attachments
- 24 account assignments

The assignment count is 7 (Cloud-Admins) + 1 (Security-Team admin) + 6 (Security-Team audit) + 2 (Developers) + 7 (Auditors) + 1 (Finance) = 24. Confirm the number in the plan before applying.

## Existing resources

If the instance already has groups or permission sets with the same names, import them instead of creating duplicates:

```powershell
terraform import aws_identitystore_group.this["Cloud-Admins"] d-xxxxxxxxxx/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
terraform import 'aws_ssoadmin_permission_set.this["LZ-Admin"]' arn:aws:sso:::permissionSet/ssoins-xxxxxxxxxxxxxxxx/ps-xxxxxxxxxxxxxxxx,arn:aws:sso:::instance/ssoins-xxxxxxxxxxxxxxxx
```

## Deployment status

This stack is **deployed and verified** (2 December 2026): 5 groups, 5 permission sets, 7 managed-policy attachments, and 24 account assignments. `terraform plan` reports no drift.

## Cost

IAM Identity Center is free. Permission sets and assignments have no charge.
