# Part 3 — Test Plan and Evidence

**Scope:** Three-tier VPCs in Production, Development, and Sandbox; routing; security groups; NACLs; gateway endpoints; Flow Logs.

**Status:** LIVE — 3 VPCs, 15 subnets, and Flow Logs deployed on 2 December 2026.

**Live result:** P3-01 through P3-14 and P3-20 passed. The three VPCs are `ROWAD-Production-VPC` (10.10.0.0/16), `ROWAD-Development-VPC` (10.20.0.0/16), and `ROWAD-Sandbox-VPC` (10.30.0.0/16). Security-group egress rules were verified live (web 1, app 2, data 0 per VPC). P3-15 through P3-18 require temporary EC2 instances; they were not run to keep the deployment at zero compute cost. P3-19 is **partially verified**: the Flow Logs are `ACTIVE` and the bucket policy was corrected for `BucketOwnerEnforced`, but no log objects exist yet because the VPCs carry no traffic (no instances). Delivery cannot be proven until a workload generates traffic.

| ID | Test | How to verify | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|
| P3-01 | Formatting | `terraform fmt -check` in `terraform/40-network` | No output | Clean | Terminal transcript | PASS |
| P3-02 | Configuration validity | `terraform validate` | `Success! The configuration is valid.` | Valid | Terminal transcript | PASS |
| P3-03 | CIDRs match the design | `aws ec2 describe-vpcs` | 10.10/16, 10.20/16, 10.30/16 | Matches | `tests/evidence/part3/` | PASS |
| P3-04 | No NAT by default | `aws ec2 describe-nat-gateways` | 0 NAT Gateways | 0 | `tests/evidence/part3/` | PASS |
| P3-05 | Subnet counts | Console / `describe-subnets` | Production/Development 6 each; Sandbox 3 | 15 total | `tests/evidence/part3/` | PASS |
| P3-06 | Web security group | Console / `describe-security-groups` | 80 and 443 from `0.0.0.0/0`; egress 8080 to app only | 2 ingress, 1 egress | `tests/evidence/part3/` | PASS |
| P3-07 | App security group | Console / `describe-security-groups` | 8080 from web; 3306 to data; 443 to AWS APIs | 1 ingress, 2 egress | `tests/evidence/part3/` | PASS |
| P3-08 | Data security group | Console / `describe-security-groups` | 3306 from app; no egress | 1 ingress, 0 egress | `tests/evidence/part3/` | PASS |
| P3-09 | Data NACL has no internet path | Console / `describe-network-acls` | No `0.0.0.0/0` ingress or egress | Confirmed | `tests/evidence/part3/` | PASS |
| P3-10 | Gateway endpoints | Console / `describe-vpc-endpoints` | S3 and DynamoDB endpoints on both private route tables | Present | `tests/evidence/part3/` | PASS |
| P3-11 | Flow Logs configured | `aws ec2 describe-flow-logs` | One Flow Log per VPC to the Log Archive bucket | 3 ACTIVE | `tests/evidence/part3/` | PASS |
| P3-12 | VPCs exist with DNS | `aws ec2 describe-vpcs` | DNS support and hostnames enabled | Enabled | `tests/evidence/part3/` | PASS |
| P3-13 | Route tables | `aws ec2 describe-route-tables` | Public has IGW; private tables have no default route | Confirmed | `tests/evidence/part3/` | PASS |
| P3-14 | No NAT Gateway | `aws ec2 describe-nat-gateways` | Empty | Empty | `tests/evidence/part3/` | PASS |
| P3-15 | Web-to-app reachability | Session Manager from a web instance | 8080 to app succeeds | Not run (no EC2) | — | SKIPPED |
| P3-16 | Internet cannot reach app/data | External probe | Connection times out | Not run (no EC2) | — | SKIPPED |
| P3-17 | App-to-data reachability | Session Manager from an app instance | 3306 to data succeeds | Not run (no EC2) | — | SKIPPED |
| P3-18 | Data cannot reach the internet | Session Manager from a data instance | HTTPS to a public host fails | Not run (no EC2) | — | SKIPPED |
| P3-19 | Flow Logs deliver | List `AWSLogs/<account>/vpc-flow-logs/` | Objects appear | Flow Logs ACTIVE; no objects (no traffic) | `tests/evidence/part3/` | PARTIAL |
| P3-20 | Cost guardrail | `aws ec2 describe-nat-gateways`; budget | No NAT Gateway charges | 0 NAT Gateways; budget $0.00 | `tests/evidence/part3/` | PASS |

## Evidence to capture

- `screenshots/part3-01-vpc.png` — VPC and CIDR
- `screenshots/part3-02-subnets.png` — three tiers and AZs
- `screenshots/part3-03-route-tables.png` — public and private routes
- `screenshots/part3-04-security-groups.png` — web, app, data rules
- `screenshots/part3-05-flow-logs.png` — Flow Log status
- CLI transcripts saved under `tests/evidence/part3/`

## Notes

- Reachability tests require temporary instances. Use the smallest instance type, Systems Manager Session Manager (no SSH), and terminate the instances after the test.
- If a workload needs package downloads, enable NAT for that account only and record the cost increase.
- Flow Logs require the Log Archive bucket policy from Part 4a. The `s3:x-amz-acl` condition was removed from the Flow Logs statement because the bucket uses `BucketOwnerEnforced` and the delivery service sends no ACL header. Objects will appear only after traffic reaches an ENI.
- Sandbox uses one AZ by design; do not expect multi-AZ resilience there.
