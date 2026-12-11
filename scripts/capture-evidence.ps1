$ErrorActionPreference = 'Continue'
# Requires an AWS CLI profile with administrator access to the management account.
# The original run used the temporary `lz-deployer` profile, which was deleted at
# project end; set AWS_PROFILE (or edit the value below) before re-running.
$env:AWS_PROFILE = 'lz-deployer'
$env:AWS_REGION = 'us-east-1'
$env:AWS_DEFAULT_REGION = 'us-east-1'
$root = Split-Path -Parent $PSScriptRoot
$evidence = Join-Path $root 'tests\evidence'
New-Item -ItemType Directory -Force -Path "$evidence\part1","$evidence\part2","$evidence\part3","$evidence\part4" | Out-Null

function Set-Mgmt {
  $env:AWS_ACCESS_KEY_ID = $null; $env:AWS_SECRET_ACCESS_KEY = $null; $env:AWS_SESSION_TOKEN = $null
  $o = aws configure export-credentials --profile lz-deployer --format env
  foreach ($l in $o) { if ($l -match '^export\s+([A-Z_]+)=(.*)$') { Set-Item -Path "env:$($matches[1])" -Value $matches[2].Trim('"') } }
}
function Set-Role($id) {
  $env:AWS_ACCESS_KEY_ID = $null; $env:AWS_SECRET_ACCESS_KEY = $null; $env:AWS_SESSION_TOKEN = $null
  $c = aws sts assume-role --role-arn "arn:aws:iam::$id`:role/OrganizationAccountAccessRole" --role-session-name lz-evidence --query Credentials --output json | ConvertFrom-Json
  $env:AWS_ACCESS_KEY_ID = $c.AccessKeyId; $env:AWS_SECRET_ACCESS_KEY = $c.SecretAccessKey; $env:AWS_SESSION_TOKEN = $c.SessionToken
}
function Save-Redacted($path, $text) {
  $t = $text | Out-String
  $t = [regex]::Replace($t, '\b\d{12}\b', '<ACCOUNT_ID>')
  $t = [regex]::Replace($t, '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}', '<EMAIL>')
  $t = [regex]::Replace($t, 'arn:aws:iam::\d{12}', 'arn:aws:iam::<ACCOUNT_ID>')
  Set-Content -Path $path -Value $t -Encoding utf8
}

# ---------------- PART 1 ----------------
Set-Mgmt
$p1 = @()
$p1 += "# Part 1 evidence - captured $(Get-Date -Format o)"
$p1 += "`n## Organization"
$p1 += aws organizations describe-organization --query "Organization.{Id:Id,FeatureSet:FeatureSet,MasterAccountId:MasterAccountId}" --output json
$p1 += "`n## OUs"
$p1 += aws organizations list-organizational-units-for-parent --parent-id r-20mj --query "OrganizationalUnits[].{Name:Name,Id:Id}" --output json
$p1 += "`n## Accounts by OU"
$ous = aws organizations list-organizational-units-for-parent --parent-id r-20mj --query "OrganizationalUnits[].{Name:Name,Id:Id}" --output json | ConvertFrom-Json
foreach ($ou in $ous) {
  $names = aws organizations list-accounts-for-parent --parent-id $ou.Id --query "Accounts[].Name" --output json | ConvertFrom-Json
  $p1 += "$($ou.Name): $($names -join ', ')"
}
$p1 += "`n## Management root summary"
$p1 += aws iam get-account-summary --query "SummaryMap.{AccountMFAEnabled:AccountMFAEnabled,AccountAccessKeysPresent:AccountAccessKeysPresent}" --output json
$p1 += "`n## Budget"
$p1 += aws budgets describe-budgets --account-id 454911205192 --query "Budgets[].{Name:BudgetName,Limit:BudgetLimit.Amount,Actual:CalculatedSpend.ActualSpend.Amount,Forecast:CalculatedSpend.ForecastedSpend.Amount}" --output json
$p1 += aws budgets describe-notifications-for-budget --account-id 454911205192 --budget-name lz-org-monthly --query "Notifications[].{Type:NotificationType,Operator:ComparisonOperator,Threshold:Threshold}" --output json
$p1 += "`n## Cost Explorer (1-3 Dec 2026)"
$p1 += aws ce get-cost-and-usage --time-period Start=2026-12-01,End=2026-12-03 --granularity DAILY --metrics UnblendedCost --query "ResultsByTime[].{Date:TimePeriod.Start,Amount:Total.UnblendedCost.Amount}" --output json
$p1 += "`n## Organizations quota"
$p1 += aws service-quotas get-service-quota --service-code organizations --quota-code L-E619E033 --query "Quota.Value" --output text
$p1 += "`n## Member root summary (P1-09 / P1-10)"
foreach ($pair in @(@('log-archive','842843772392'),@('security-tooling','590132201685'),@('shared-services','298791239976'),@('production','930088281257'),@('development','672281861997'),@('sandbox','406387603361'))) {
  Set-Role $pair[1]
  $s = aws iam get-account-summary --query "SummaryMap.{AccountMFAEnabled:AccountMFAEnabled,AccountAccessKeysPresent:AccountAccessKeysPresent}" --output json | ConvertFrom-Json
  $p1 += "$($pair[0]): MFA=$($s.AccountMFAEnabled) Keys=$($s.AccountAccessKeysPresent)"
}
Save-Redacted "$evidence\part1\verification.txt" $p1

# ---------------- PART 2 ----------------
Set-Mgmt
$p2 = @()
$p2 += "# Part 2 evidence - captured $(Get-Date -Format o)"
$p2 += "`n## Instances"
$p2 += aws sso-admin list-instances --query "Instances[].InstanceArn" --output text
$p2 += "`n## Groups"
$p2 += aws identitystore list-groups --identity-store-id d-906669f982 --query "Groups[].DisplayName" --output text
$p2 += "`n## Permission sets and policies"
$ps = aws sso-admin list-permission-sets --instance-arn arn:aws:sso:::instance/ssoins-72234e485e3aab2f --query "PermissionSets[]" --output json | ConvertFrom-Json
foreach ($p in $ps) {
  $d = aws sso-admin describe-permission-set --instance-arn arn:aws:sso:::instance/ssoins-72234e485e3aab2f --permission-set-arn $p --query "PermissionSet.{Name:Name,SessionDuration:SessionDuration}" --output json | ConvertFrom-Json
  $m = aws sso-admin list-managed-policies-in-permission-set --instance-arn arn:aws:sso:::instance/ssoins-72234e485e3aab2f --permission-set-arn $p --query "AttachedManagedPolicies[].Name" --output json | ConvertFrom-Json
  $p2 += "$($d.Name) [$($d.SessionDuration)]: $($m -join ', ')"
}
$p2 += "`n## Assignment matrix"
$accounts = @('454911205192','842843772392','590132201685','298791239976','930088281257','672281861997','406387603361')
$grand = 0
foreach ($p in $ps) {
  $name = aws sso-admin describe-permission-set --instance-arn arn:aws:sso:::instance/ssoins-72234e485e3aab2f --permission-set-arn $p --query "PermissionSet.Name" --output text
  $accs = @()
  foreach ($a in $accounts) {
    $n = aws sso-admin list-account-assignments --instance-arn arn:aws:sso:::instance/ssoins-72234e485e3aab2f --account-id $a --permission-set-arn $p --query "length(AccountAssignments[])" --output text
    if ($n -match '^\d+$' -and [int]$n -gt 0) { $accs += "$a($n)"; $grand += [int]$n }
  }
  $p2 += "$name -> $($accs -join ', ')"
}
$p2 += "TOTAL ASSIGNMENTS: $grand"
$p2 += "`n## IAM users"
$p2 += "management: " + (aws iam list-users --query "Users[].UserName" --output text)
foreach ($pair in @(@('log-archive','842843772392'),@('security-tooling','590132201685'),@('shared-services','298791239976'),@('production','930088281257'),@('development','672281861997'),@('sandbox','406387603361'))) {
  Set-Role $pair[1]
  $u = aws iam list-users --query "Users[].UserName" --output text
  if ([string]::IsNullOrWhiteSpace($u)) { $u = '(none)' }
  $p2 += "$($pair[0]): $u"
}
Save-Redacted "$evidence\part2\verification.txt" $p2

# ---------------- PART 3 ----------------
$p3 = @()
$p3 += "# Part 3 evidence - captured $(Get-Date -Format o)"
foreach ($pair in @(@('production','930088281257'),@('development','672281861997'),@('sandbox','406387603361'))) {
  Set-Role $pair[1]
  $p3 += "`n## $($pair[0])"
  $p3 += aws ec2 describe-vpcs --filters "Name=tag:Project,Values=ROWAD" --query "Vpcs[].{Name:Tags[?Key=='Name']|[0].Value,Id:VpcId,Cidr:CidrBlock,DnsSupport:EnableDnsSupport,DnsHostnames:EnableDnsHostnames}" --output json
  $p3 += "Subnets: " + (aws ec2 describe-subnets --filters "Name=tag:Project,Values=ROWAD" --query "length(Subnets[])" --output text)
  $p3 += "FlowLogs: " + (aws ec2 describe-flow-logs --query "FlowLogs[].{Status:FlowLogStatus,Destination:LogDestination}" --output json)
  $p3 += "NAT gateways: " + (aws ec2 describe-nat-gateways --query "length(NatGateways[])" --output text)
  $p3 += "Security groups: " + (aws ec2 describe-security-groups --filters "Name=tag:Project,Values=ROWAD" --query "SecurityGroups[].{Name:GroupName,Ingress:length(IpPermissions),Egress:length(IpPermissionsEgress)}" --output json)
  $p3 += "VPC endpoints: " + (aws ec2 describe-vpc-endpoints --query "VpcEndpoints[].{Service:ServiceName,Type:VpcEndpointType}" --output json)
}
Save-Redacted "$evidence\part3\verification.txt" $p3

# ---------------- PART 4 ----------------
Set-Mgmt
$p4 = @()
$p4 += "# Part 4 evidence - captured $(Get-Date -Format o)"
$p4 += "`n## Trail"
$p4 += aws cloudtrail describe-trails --trail-name-list lz-org-trail --query "trailList[].{Name:Name,IsOrganizationTrail:IsOrganizationTrail,IsMultiRegion:IsMultiRegionTrail,LogFileValidation:LogFileValidationEnabled,S3:S3BucketName,KmsKey:KmsKeyId,CloudWatch:CloudWatchLogsLogGroupArn}" --output json
$p4 += "`n## Trail status"
$p4 += aws cloudtrail get-trail-status --name lz-org-trail --query "{IsLogging:IsLogging,LatestDeliveryTime:LatestDeliveryTime}" --output json
$p4 += "`n## Log streams"
$p4 += aws logs describe-log-streams --log-group-name "/aws/cloudtrail/lz-org-trail" --order-by LastEventTime --descending --max-items 5 --query "logStreams[].logStreamName" --output json
$p4 += "`n## Organization Config rules"
$p4 += aws configservice describe-organization-config-rules --query "OrganizationConfigRules[].OrganizationConfigRuleName" --output text
$p4 += "`n## Alarms"
$p4 += aws cloudwatch describe-alarms --query "MetricAlarms[].{Name:AlarmName,State:StateValue}" --output json
$p4 += "`n## Delegated administrators"
$p4 += aws organizations list-delegated-administrators --query "DelegatedAdministrators[].{Id:Id,Status:Status}" --output json

Set-Role 590132201685
$p4 += "`n## Security Hub standards"
$p4 += aws securityhub get-enabled-standards --query "StandardsSubscriptions[].{Arn:StandardsArn,Status:StandardsStatus}" --output json
$p4 += "`n## GuardDuty"
$p4 += aws guardduty get-detector --detector-id a0d11bf37678b570f10f21fa74bc3111 --query "{Status:Status,Frequency:FindingPublishingFrequency}" --output json
$p4 += "`n## Access Analyzer"
$p4 += aws accessanalyzer list-analyzers --query "analyzers[].{Name:name,Type:type,Status:status}" --output json
$p4 += "`n## Config aggregator"
$p4 += aws configservice describe-configuration-aggregators --query "ConfigurationAggregators[].{Name:ConfigurationAggregatorName,Org:OrganizationAggregationSource}" --output json
$p4 += "`n## SNS subscriptions"
$p4 += aws sns list-subscriptions --query "Subscriptions[].{Protocol:Protocol,Arn:SubscriptionArn}" --output json

Set-Role 842843772392
$p4 += "`n## S3 delivery counts"
$all = aws s3api list-objects-v2 --bucket lz-log-archive-842843772392-us-east-1 --query "Contents[].Key" --output json | ConvertFrom-Json
$p4 += "Total objects: " + ($all | Measure-Object).Count
$p4 += "CloudTrail objects: " + (($all | Where-Object { $_ -like '*CloudTrail*' }) | Measure-Object).Count
$p4 += "CloudTrail-Digest objects: " + (($all | Where-Object { $_ -like '*CloudTrail-Digest*' }) | Measure-Object).Count
$p4 += "Config objects: " + (($all | Where-Object { $_ -like '*/Config/*' }) | Measure-Object).Count
$p4 += "Flow Log objects: " + (($all | Where-Object { $_ -like '*vpc-flow-logs*' }) | Measure-Object).Count
Save-Redacted "$evidence\part4\verification.txt" $p4

Write-Output "Evidence written to $evidence"
