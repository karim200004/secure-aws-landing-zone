# Part 1 — AWS Organizations bootstrap

This stack creates the organization, four OUs, six member accounts, and the organization budget. It must be run from the **management account**.

## What it creates

| Resource | Name | Notes |
|---|---|---|
| Organization | — | All Features, SCP type enabled, trusted access for six services |
| OU | `Security` | Log Archive + Security Tooling |
| OU | `Infrastructure` | Shared Services |
| OU | `Workloads` | Production + Development |
| OU | `Sandbox` | Sandbox |
| Account | `ROWAD-Security-Log-Archive` | Root email from `terraform.tfvars` |
| Account | `ROWAD-Security-Tooling` | Root email from `terraform.tfvars` |
| Account | `ROWAD-Infra-Shared-Services` | Root email from `terraform.tfvars` |
| Account | `ROWAD-Workloads-Prod` | Root email from `terraform.tfvars` |
| Account | `ROWAD-Workloads-Dev` | Root email from `terraform.tfvars` |
| Account | `ROWAD-Sandbox` | Root email from `terraform.tfvars` |
| Budget | `lz-org-monthly` | 50/80/100% actual + 100% forecasted |
| Password policy | — | 14+ chars, complexity, 24-password reuse prevention |

## What it does not create

- SCPs (Part 5)
- Tag policies (Part 5)
- IAM Identity Center groups/permission sets (Part 2)
- VPCs (Part 3)
- CloudTrail, Config, GuardDuty, Security Hub (Part 4)
- Per-account budgets (created in a later stage with provider aliases)

## Prerequisites

1. Management account is activated for AWS services.
2. Root MFA is enabled.
3. No root access keys exist.
4. Cost Explorer is enabled (Billing and Cost Management → Cost Explorer → Enable).
5. Six unique root email addresses are available.
6. The caller can create organizations, OUs, accounts, IAM password policies, and budgets.

## Commands

```powershell
cd terraform/00-bootstrap
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars
```

Set `root_mfa_confirmed = true` only after MFA is active on the root user.

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan -out=part1.tfplan
```

Review the plan. It should show:

- 1 organization
- 4 organizational units
- 6 member accounts
- 1 budget
- 1 password policy
- 1 `terraform_data` security gate

Then, with explicit approval:

```powershell
terraform apply part1.tfplan
```

## Expected duration

Account creation is asynchronous. Six accounts can take 5–20 minutes. Terraform waits for each account to reach `ACTIVE`.

## After apply

For each of the six accounts:

1. Open the root email inbox.
2. Follow the AWS account activation/password email.
3. Set a strong root password.
4. Sign in as root and enable MFA.
5. Do **not** create root access keys.
6. Optionally set alternate contacts.

Verify from the management account:

```powershell
aws organizations list-accounts --query "Accounts[].{Name:Name,Id:Id,Status:Status,Email:Email}" --output table
```

Verify each account's root MFA status by assuming its `OrganizationAccountAccessRole` and calling:

```powershell
aws iam get-account-summary --query "SummaryMap.{RootMFA:AccountMFAEnabled,RootKeys:AccountAccessKeysPresent}" --output table
```

## Cost

Organizations, OUs, accounts, IAM, and the first two budgets per account are free. This stack creates no paid resources.

## Safety

- `prevent_destroy` protects the organization, OUs, and accounts.
- `close_on_deletion = false` prevents Terraform from closing accounts.
- `iam_user_access_to_billing = "DENY"` limits billing access in member accounts to root.
- Never run `terraform destroy` on this stack without an explicit, reviewed account-closure plan.
