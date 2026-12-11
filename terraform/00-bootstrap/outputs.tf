output "organization_id" {
  description = "AWS Organizations organization ID."
  value       = aws_organizations_organization.this.id
}

output "root_id" {
  description = "Organization root ID."
  value       = aws_organizations_organization.this.roots[0].id
}

output "ou_ids" {
  description = "Map of logical OU name to OU ID."
  value       = local.ou_ids
}

output "account_ids" {
  description = "Map of logical account name to AWS account ID."
  value       = { for key, account in aws_organizations_account.this : key => account.id }
}

output "account_names" {
  description = "Map of logical account name to AWS account name."
  value       = { for key, account in aws_organizations_account.this : key => account.name }
}

output "account_role_arns" {
  description = "Cross-account role ARN in each member account."
  value = {
    for key, account in aws_organizations_account.this :
    key => "arn:aws:iam::${account.id}:role/OrganizationAccountAccessRole"
  }
}
