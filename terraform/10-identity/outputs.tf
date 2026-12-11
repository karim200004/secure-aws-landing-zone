output "group_ids" {
  description = "Map of group name to Identity Store group ID."
  value       = { for name, group in aws_identitystore_group.this : name => group.group_id }
}

output "permission_set_arns" {
  description = "Map of permission set name to ARN."
  value       = { for name, ps in aws_ssoadmin_permission_set.this : name => ps.arn }
}

output "assignment_count" {
  description = "Number of group-to-account permission set assignments."
  value       = length(aws_ssoadmin_account_assignment.this)
}

output "assignments" {
  description = "Assignment summary for documentation and handoff."
  value = {
    for key, assignment in local.assignments : key => {
      group          = assignment.group
      permission_set = assignment.permission_set
      account        = assignment.account
    }
  }
}
