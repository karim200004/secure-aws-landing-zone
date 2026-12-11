# Architecture diagrams

Mermaid diagrams of the deployed Parts 1–4 baseline. They render on GitHub and in most Markdown viewers.

## 1. Organization and OU structure

```mermaid
graph TD
    ROOT["Root<br/>o-2qxrshsc7f"]
    MGMT["Management<br/>454911205192<br/>hackerlevel0x01"]
    ROOT --> MGMT

    ROOT --> SEC["Security OU<br/>ou-20mj-ts7hv9z9"]
    ROOT --> INFRA["Infrastructure OU<br/>ou-20mj-k044bi6w"]
    ROOT --> WORK["Workloads OU<br/>ou-20mj-vjktjuxm"]
    ROOT --> SBOX["Sandbox OU<br/>ou-20mj-d1hhwk3i"]

    SEC --> LA["ROWAD-Security-Log-Archive<br/>842843772392"]
    SEC --> ST["ROWAD-Security-Tooling<br/>590132201685"]
    INFRA --> SS["ROWAD-Infra-Shared-Services<br/>298791239976"]
    WORK --> PROD["ROWAD-Workloads-Prod<br/>930088281257"]
    WORK --> DEV["ROWAD-Workloads-Dev<br/>672281861997"]
    SBOX --> SB["ROWAD-Sandbox<br/>406387603361"]
```

## 2. Network baseline (Per workload account)

```mermaid
graph TB
    IGW["Internet Gateway"]
    PUB["Public subnets<br/>AZ-a / AZ-b"]
    APP["Private app subnets<br/>AZ-a / AZ-b"]
    DATA["Private data subnets<br/>AZ-a / AZ-b<br/>no internet route"]
    S3["S3 gateway endpoint"]
    DDB["DynamoDB gateway endpoint"]
    FL["VPC Flow Logs<br/>→ Log Archive S3"]

    IGW --> PUB
    PUB -->|"8080"| APP
    APP -->|"3306"| DATA
    APP --> S3
    APP --> DDB
    PUB -.-> FL
    APP -.-> FL
    DATA -.-> FL
```

| VPC | CIDR | Subnets | AZs |
|---|---|---|---|
| `ROWAD-Production-VPC` | 10.10.0.0/16 | 6 (2 public, 2 app, 2 data) | 2 |
| `ROWAD-Development-VPC` | 10.20.0.0/16 | 6 (2 public, 2 app, 2 data) | 2 |
| `ROWAD-Sandbox-VPC` | 10.30.0.0/16 | 3 (1 public, 1 app, 1 data) | 1 |

No NAT Gateway. Private workloads reach only S3 and DynamoDB through free gateway endpoints.

## 3. Logging and detection flow

```mermaid
graph LR
    subgraph "All 7 accounts"
        CT["CloudTrail<br/>management events"]
        CFG["AWS Config<br/>recorder"]
        GD["GuardDuty"]
        SH["Security Hub"]
        AA["Access Analyzer"]
    end

    CT -->|"org trail"| BUCKET["S3 log archive<br/>SSE-KMS, deny delete"]
    CT -->|"trail copy"| CW["CloudWatch Logs<br/>/aws/cloudtrail/lz-org-trail"]
    CFG --> BUCKET
    CW --> ALARMS["6 metric filters + alarms"]
    ALARMS --> SNS["SNS lz-security-alerts<br/>Security Tooling"]
    SH -->|"HIGH/CRITICAL"| EB["EventBridge rule"]
    EB --> SNS
    CFG --> AGG["Org Config aggregator"]
    GD --> SH
```

## 4. Access model

```mermaid
graph LR
    USER["Human user"] --> IDC["IAM Identity Center<br/>ssoins-72234e485e3aab2f"]
    IDC --> G1["Cloud-Admins"]
    IDC --> G2["Security-Team"]
    IDC --> G3["Developers"]
    IDC --> G4["Auditors"]
    IDC --> G5["Finance"]
    G1 -->|"LZ-Admin"| ACC["AWS accounts"]
    G2 -->|"LZ-Admin / LZ-SecurityAudit"| ACC
    G3 -->|"LZ-Developer"| ACC
    G4 -->|"LZ-Auditor"| ACC
    G5 -->|"LZ-Finance"| ACC
```
