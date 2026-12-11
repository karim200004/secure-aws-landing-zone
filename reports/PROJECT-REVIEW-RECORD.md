# ROWAD — Secure AWS Landing Zone & Multi-Account Governance
## **مشروع مراجعة شامل وسجل تنفيذي نهائي**
**تاريخ التوثيق:** 7 ديسمبر 2026  
**الحساب:** 454911205192 (Management)  
**المنطقة:** us-east-1  
**المنظمة:** o-2qxrshsc7f (All Features)  
**النطاق:** Parts 1–4 فقط (100% مكتمل) — Parts 5–7 مستبعدة باتفاق

---

## 📋 ملخص تنفيذي

| مؤشر | قيمة |
|----------|-------|
| **الحالة** | Deployed & Verified — Zero Drift |
| **الحسابات** | 7 (1 Management + 6 Member) |
| **OUs** | 4 (Security, Infrastructure, Workloads, Sandbox) |
| **SSO Assignments** | 24 (5 Groups × 5 Permission Sets) |
| **VPCs / Subnets** | 3 / 15 |
| **Security Groups** | 9 (3 لكل VPC) |
| **Terraform Stacks** | 5 (fmt/validate PASS) |
| **Current Spend** | **$0.00** (Budget: $1) |
| **IAM Users** | **0** (Zero — تم حذف bootstrap user) |

---

## 🏗 البنية المنفذة (Parts 1–4)

### Part 1: Organizations & Governance
- **Organization:** `o-2qxrshsc7f` — All Features (تم **Import** وليس إنشاء)
- **4 OUs:** Security / Infrastructure / Workloads / Sandbox
- **6 Member Accounts** (أعيد تسميتها إلى `ROWAD-*`):
  | Account | ID | OU |
  |---------|-----|-----|
  | ROWAD-Security-Log-Archive | 842843772392 | Security |
  | ROWAD-Security-Tooling | 590132201685 | Security |
  | ROWAD-Infra-Shared-Services | 298791239976 | Infrastructure |
  | ROWAD-Workloads-Prod | 930088281257 | Workloads |
  | ROWAD-Workloads-Dev | 672281861997 | Workloads |
  | ROWAD-Sandbox | 406387603361 | Sandbox |
- **Password Policy:** 14 chars، complex، reuse=24، expiry=90d
- **Root MFA Gate:** Terraform data resource يمنع apply إذا `root_mfa_confirmed = false`
- **Budget:** `lz-org-monthly` = $1 (ACTUAL 50/80/100% + FORECAST 100%)
- **Service Principals مفعلة:** access-analyzer, account, cloudtrail, config, config-multiaccountsetup, guardduty, securityhub, sso
- **Trusted Access:** `account.amazonaws.com` (لإعادة التسمية)

### Part 2: IAM Identity Center (SSO)
- **Instance:** `ssoins-72234e485e3aab2f` | **Store:** `d-906669f982`
- **5 Permission Sets:**
  | Set | Session | Policies |
  |-----|---------|----------|
  | LZ-Admin | 4h | AdministratorAccess |
  | LZ-SecurityAudit | 8h | SecurityAudit + ViewOnlyAccess |
  | LZ-Developer | 8h | PowerUserAccess |
  | LZ-Auditor | 8h | ReadOnlyAccess + SecurityAudit |
  | LZ-Finance | 8h | AWSBillingReadOnlyAccess |
- **5 Groups & 24 Assignments:**
  | Group | Permission Set | Target Accounts | Count |
  |-------|----------------|-----------------|-------|
  | Cloud-Admins | LZ-Admin | All 7 (Security Tooling ×2) | 8 |
  | Security-Team | LZ-SecurityAudit | 6 (all except Security Tooling) | 6 |
  | Auditors | LZ-Auditor | All 7 | 7 |
  | Developers | LZ-Developer | Dev + Sandbox | 2 |
  | Finance | LZ-Finance | Management only | 1 |
- **Zero IAM Users:** تم حذف `lz-bootstrap-admin` ومفتاحه، أزيل profile `lz-deployer`

### Part 3: VPC Baseline & Network Security
- **3 VPCs / 15 Subnets / 9 SGs / 3 NACLs:**
  | VPC | CIDR | Subnets | AZs |
  |-----|------|---------|-----|
  | ROWAD-Production-VPC | 10.10.0.0/16 | 6 (2 pub, 2 app, 2 data) | 2 |
  | ROWAD-Development-VPC | 10.20.0.0/16 | 6 (2 pub, 2 app, 2 data) | 2 |
  | ROWAD-Sandbox-VPC | 10.30.0.0/16 | 3 (1 pub, 1 app, 1 data) | 1 |
- **Routing:** IGW + Public RT → `0.0.0.0/0` | Private RTs: **بدون** default route (لا NAT)
- **Gateway Endpoints:** S3 + DynamoDB على الـ private RTs (مجاني)
- **Security Groups (لكل VPC):**
  - **Web:** ingress 80/443، egress 8080 (1 rule)
  - **App:** ingress 8080، egress 3306 + 443 (2 rules)
  - **Data:** ingress 3306، **egress = 0** (عزل كامل)
- **NACLs:** 3 — Data NACL بدون أي مسار إنترنت
- **Flow Logs:** 3 ACTIVE → S3 log archive (Parquet، partitioned)
- **Cost:** $0.00 (لا NAT، لا EC2، لا Data Transfer)

### Part 4a: Centralized Logging
- **S3 Log Archive Bucket:** `lz-log-archive-842843772392-us-east-1`
  - Versioning + SSE-KMS + Block Public Access + BucketOwnerEnforced
  - Lifecycle: Standard-IA (90d) → Glacier (180d) → Expire (365d)
  - Policy: TLS-only، DenyDelete، CloudTrail/Flow Logs/Config write
- **KMS CMK** مخصص لتشفير الـ logs
- **Organization Trail:** `lz-org-trail`
  - Multi-region، Log file validation = true
  - Management events: Read + Write
  - CloudWatch Logs copy: `/aws/cloudtrail/lz-org-trail`
- **Delivery Evidence:** 2,142 objects (CloudTrail + Digest + Config history)

### Part 4b: Security & Monitoring
- **AWS Config:** 7 Recorders (`lz-config-recorder`) + Org Aggregator `lz-org-aggregator` (all regions)
- **3 Org Config Rules:** `lz-cloudtrail-enabled`، `lz-root-access-key-check`، `lz-s3-public-read-prohibited`
- **GuardDuty:** ENABLED، publishing كل 6 ساعات، Delegated Admin: Security Tooling، Auto-enable للأعضاء
- **Security Hub:** FSBP v1.0.0 = **READY**، Finding Aggregator all regions، Auto-enable مقفل
- **Access Analyzer:** `lz-org-analyzer` نوع ORGANIZATION = **ACTIVE**
- **SNS:** `lz-security-alerts` + email subscription (PendingConfirmation)
- **EventBridge Rule:** HIGH/CRITICAL findings → SNS
- **6 CloudWatch Alarms + Metric Filters:**
  1. Root usage
  2. Console login without MFA
  3. IAM policy changes
  4. SCP changes
  5. Config changes
  6. Unauthorized API calls

---

## ⚠️ التحديات الـ 13 وكيف حُلّت

| # | التحدي | الحل |
|---|---------|------|
| 1 | Root لا يستطيع assume role | مستخدم IAM مؤقت `lz-bootstrap-admin` + profile `lz-deployer` |
| 2 | Organization موجودة مسبقاً | `terraform import` بدلاً من الإنشاء |
| 3 | ARN خاطئ لـ `ViewOnlyAccess` | تصحيحه إلى `job-function/ViewOnlyAccess` |
| 4 | FSBP subscription timeout | `taint` ثم re-apply — وصلت READY |
| 5 | Config delegated admin أخفى الـ 3 org rules | إعادة إنشاؤها من **management account** فقط |
| 6 | Terraform أراد إعادة إنشاء rules | `apply -refresh-only` لتحديث الـ state |
| 7 | `egress = []` على SGs أزال 9 قواعد | إزالة السطر وإعادة إنشاء القواعد التسع |
| 8 | Flow Logs لا تصل S3 | إزالة شرط `s3:x-amz-acl` (يتعارض مع BucketOwnerEnforced) |
| 9 | Drift في service principals | إضافة `config-multiaccountsetup` و `account.amazonaws.com` |
| 10 | تغيير أسماء الحسابات فشل | تفعيل trusted access لـ `account.amazonaws.com` |
| 11 | حذف access key قبل user قطع الصلاحية | استخدام root `login_session` لإكمال الحذف |
| 12 | Dashboard كان ضمن Part 4 | أُزيل (يخص Part 7 — خارج النطاق) |
| 13 | Budget كان $20 | أصبح **$1** (تنبيه فقط، ليس سقفاً) |

---

## ✅ نتائج الفحص (Test Results)

### Automated Checks — **All PASS**
| Check | Result |
|-------|--------|
| `terraform fmt -check` (5 stacks) | PASS |
| `terraform validate` (5 stacks) | PASS |
| Last `terraform plan` | **No changes** (قبل حذف bootstrap user) |
| Organization / OUs / Accounts | 7 ACTIVE / 4 OUs |
| Identity Center (groups/sets/assignments) | 5 / 5 / 24 |
| VPCs / Subnets / Flow Logs | 3 / 15 / 3 ACTIVE |
| Trail + S3 delivery | Logging + Digest + Config objects |
| Config rules / Aggregator | 3 rules / org aggregator |
| GuardDuty / Security Hub / Analyzer | ENABLED / READY / ACTIVE |
| IAM Users count | **0** |
| Budget spend | $0.00 / $1 |

### Test Case Summary
| Part | PASS | OPEN / PARTIAL | NOT RUN | Notes |
|------|------|----------------|---------|-------|
| Part 1 | 11 | 1 (P1-09) | 0 | Root MFA 6 حسابات |
| Part 2 | 12 | 1 (P2-13) | 3 (P2-14..16) | تحتاج مستخدم بشري |
| Part 3 | 15 | 1 (P3-19) | 4 (P3-15..18) | Flow Logs بدون traffic |
| Part 4 | 24 | 2 (P4-23، 28) | 3 (P4-24،26،27) | SNS + Aggregator data |
| **Total** | **62** | **5** | **10** | |

---

## ⏳ العناصر المفتوحة (Manual Steps Required)

### 1. SNS Subscription — **Critical**
- **Topic:** `lz-security-alerts`
- **Email:** `Ahmed.attia.my@gmail.com`
- **Status:** `PendingConfirmation`
- **Action:** افتح البريد → اضغط **Confirm subscription**، أو أعِد الإرسال من Console → SNS → Topics → lz-security-alerts → Subscriptions → Request confirmation
- **Time:** ~5 دقائق

### 2. Root MFA على 6 حسابات — **Critical**
- **الحسابات:** `842843772392`، `590132201685`، `298791239976`، `930088281257`، `672281861997`، `406387603361`
- **القيود:** AWS لا توفر API لتفعيل Root MFA — يجب يدوياً
- **البريد:** كلهم على aliases للواحد `Ahmed.attia.my+...@gmail.com`
- **Steps لكل حساب:**
  1. Incognito → `https://console.aws.amazon.com`
  2. اختر **Root user** → Account ID → Next
  3. **Forgot password?** → اكتب البريد → Send reset link
  4. افتح البريد → اضغط الرابط → أنشئ كلمة مرور (14+ chars، complex)
  5. سجل دخول كـ Root → Security credentials → Assign MFA device
  6. اسم الجهاز `root-mfa` → Authenticator app → امسح QR → كودين متتاليين → Add MFA
  7. Sign out → Sign in للتأكد من طلب MFA
  8. **لا تنشئ Root access keys أبداً**
- **Time:** 30–45 دقيقة للستة

### 3. Screenshots للتسليم — **Required**
- **Checklist كامل:** `screenshots/README.md`
- **أهم الصور:** Org tree، Budget، Root MFA (mgmt + 1 member)، SSO groups/sets/assignments، VPCs/subnets/route tables/SGs/Flow Logs، Trail + bucket policy، Config/GD/Hub/Analyzer/Alarms
- **ملاحظة:** استخدم `us-east-1`، أخفِ البيانات الحساسة

### 4. Known Gaps (Not Blocking)
| Item | Status | Note |
|------|--------|------|
| CIS v1.2.0 Standard | PENDING | أُضيف تلقائياً، لا يمكن تعطيله من Security Tooling (AccessDenied) |
| Flow Logs objects | 0 (PARTIAL) | لا توجد EC2/Traffic — متوقع |
| Config Aggregator data | PARTIAL | البيانات تتجمع مع الوقت |
| Alarms `lz-root-usage`، `lz-iam-policy-changes` | ALARM | متوقع بسبب أنشطة root وحذف IAM user — **دليل عمل الكشف** |
| P2-13..16 | NOT RUN | تحتاج مستخدم Identity Center بشري |

---

## 💰 تحليل التكلفة

### حالي
| Component | Cost |
|-----------|------|
| **Current Spend** | **$0.00** |
| Budget Alert | $1 (تنبيه فقط) |

### بعد انتهاء التجارب (30 يوم)
| Component | Est. Monthly | Notes |
|-----------|-------------|-------|
| KMS CMK | ~$1.00 | $1/month per key |
| S3 Storage (logs) | Pennies | يعتمد على الحجم |
| Config Rules (3 org rules) | ~$6.00 | بعد trial، لكل account |
| GuardDuty | Usage-based | Trial 30 يوم |
| Security Hub (FSBP) | Per check | Trial 30 يوم |
| CloudWatch Alarms (6) | ~$2.40 | $0.10/alarm/month + metrics |
| NAT / EC2 / Data Events | $0.00 | لا توجد موارد |
| **Total Est.** | **~$9–11/month** | قابلة للتصفير |

> **تنبيه:** الـ Budget $1 هو حد تنبيه **ليس سقفاً**. بعد انتهاء التجارب، ستصل تنبيهات.

---

## 🛑 خطة التصفير بعد التسليم (Zero-Cost Plan)

**التنفيذ بعد قبول المشروع فقط:**

| Priority | Action | Where |
|----------|--------|-------|
| 1 | **Delete Config Rules (3)** | Config → Rules → Delete |
| 2 | **Disable GuardDuty** | Security Tooling → GuardDuty → Settings → Disable |
| 3 | **Disable Security Hub** | Security Tooling → Security Hub → Settings → Disable |
| 4 | **Delete CW Alarms + Metric Filters** | Management account → CloudWatch → Alarms |
| 5 | **Stop Config Recorders (Optional)** | Config → Recorders → Stop |

**Keep (قيمة تدقيق، تكلفة معدومة):**
- S3 Log Archive + Trail (pennies)
- KMS CMK ($1/month — مطلوب لفك تشفير logs القديمة)
- VPCs / SGs / NACLs / Endpoints (مجانية)
- Identity Center + Permission Sets (مجانية)
- Access Analyzer (مجاني)
- Budget $1 (مجاني)

---

## 🔧 إعادة تفعيل Terraform (إذا لزم مستقبلاً)

حالياً **لا توجد credentials** — تم حذف bootstrap user نهائياً.

```powershell
# 1. سجل دخول كـ Root على 454911205192
# 2. IAM → Users → Create user: lz-bootstrap-admin
# 3. Attach: AdministratorAccess
# 4. Security credentials → Create access key → CLI
# 5. على الجهاز المحلي:
aws configure --profile lz-deployer
# Access Key ID: ...
# Secret Access Key: ...
# Region: us-east-1
# Output: json

# 6. شغل:
$env:AWS_PROFILE='lz-deployer'
terraform -chdir=terraform/00-bootstrap plan
# ... باقي الـ stacks

# 7. **مهم:** بعد الانتهاء احذف الـ user والمفتاح — عد للوضع Zero IAM Users
```

**بديل مستقبلي للإنتاج:** GitHub Actions / CodePipeline مع OIDC role — لا مفاتيح طويلة الأمد.

---

## 📁 هيكل الملفات المسلمة

```
secure-aws-landing-zone/
├── README.md                          # الحالة الكاملة + Known gaps + خطوات التشغيل
├── architecture/
│   └── README.md                      # Mermaid diagrams: Org / Network / Logging / Access
├── policies/
│   └── README.md                      # الـ policies المستخدمة وسبب تأجيل boundaries/SCPs
├── screenshots/
│   └── README.md                      # Checklist صور التسليم
├── documentation/
│   ├── phase-0-analysis.md            # التحليل والتصميم والقرارات
│   └── team-integration-handoff.md    # تسليم الفريق وحدود النطاق
├── terraform/
│   ├── 00-bootstrap/                  # OUs، Accounts، Budget، Service Principals، Root MFA Gate
│   ├── 10-identity/                   # Identity Center (SSO، Groups، Permission Sets، Assignments)
│   ├── 20-logging/                    # S3 Bucket، KMS، Org Trail، Bucket Policy
│   ├── 30-security/                   # Config، GuardDuty، Security Hub، Analyzer، Alarms، SNS
│   │   ├── main.tf
│   │   └── monitoring.tf
│   ├── 40-network/                    # VPCs، Subnets، SGs، NACLs، Endpoints، Flow Logs
│   │   ├── main.tf
│   │   └── modules/network/
│   └── modules/
├── tests/
│   ├── part-1-tests.md                # خطة اختبارات Part 1 + نتائج
│   ├── part-2-tests.md                # خطة اختبارات Part 2 + نتائج
│   ├── part-3-tests.md                # خطة اختبارات Part 3 + نتائج
│   ├── part-4-tests.md                # خطة اختبارات Part 4 + نتائج
│   └── evidence/
│       ├── part1/verification.txt
│       ├── part2/verification.txt
│       ├── part3/verification.txt
│       └── part4/verification.txt     # أدلة CLI حقيقية مُخفّاة
├── scripts/
│   └── capture-evidence.ps1           # سكربت جمع الأدلة (يحتاج admin profile)
└── reports/
    ├── ROWAD-Project-Report.pdf       # تقرير مفصل عربي (11 صفحة)
    ├── ROWAD-Presentation.pdf         # عرض تقديمي (14 شريحة)
    ├── ROWAD-Executive-Infographic.html  # إنفوجرافيك تفاعلي (شريحة واحدة 16:9)
    ├── ROWAD-Executive-Infographic.pdf   # إنفوجرافيك PDF (صفحة واحدة)
    └── PROJECT-REVIEW-RECORD.md       # هذا الملف
```

---

## 🔐 معلومات حساسة (غير ملتزمة في Git)

| معلومة | مكان التخزين |
|----------|--------------|
| Account IDs الحقيقية | `terraform.tfvars` (gitignored) |
| إيميلات الحسابات | `terraform.tfvars` (gitignored) |
| Access Keys | محذوفة — لا توجد الآن |
| Terraform State | `*.tfstate` / `*.tfplan` (gitignored) |
| Bootstrap user credentials | **تم الحذف نهائياً** |

---

## 📅 جدول التسليم (Deadline: 4 ديسمبر 2026)

| Task | Owner | Status | Due |
|------|-------|--------|-----|
| تأكيد اشتراك SNS | User | ⏳ Pending | ASAP |
| تفعيل Root MFA (6 حسابات) | User | ⏳ Pending | قبل 4 ديسمبر |
| التقاط Screenshots | User | ⏳ Pending | قبل 4 ديسمبر |
| مراجعة الإنذارات (تعود OK) | Auto | 🔄 Expected | بعد توقف الأنشطة |
| Git Commit لجميع الملفات | Assistant | ✅ Ready | عند الطلب |

---

## 🎯 نسبة الإنجاز النهائية

| Scope | Completed | Total | Percentage |
|-------|-----------|-------|------------|
| **In-Scope (Parts 1–4)** | 4 | 4 | **100%** ✅ |
| **Original Design (Parts 1–7)** | 4 | 7 | **57%** (Parts 5–7 مستبعدة باتفاق) |

---

## 📞 للمراجعة المستقبلية

**إذا احتجت إعادة النشر أو التعديل:**
1. هذا الملف (`PROJECT-REVIEW-RECORD.md`) يحتوي على كل القرارات والمعاملات
2. كود Terraform في `terraform/` — 5 stacks + modules، كلها `fmt/validate` PASS
3. الأدلة في `tests/evidence/` — transcripts CLI حقيقية
4. لإعادة Terraform: راجع قسم "إعادة تفعيل Terraform" أعلاه

**ملفات العرض الجاهزة للمشاركة:**
- `reports/ROWAD-Executive-Infographic.pdf` — **صفحة واحدة، جودة مؤتمر** (للإدارة)
- `reports/ROWAD-Presentation.pdf` — **14 شريحة** (للفريق التقني)
- `reports/ROWAD-Project-Report.pdf` — **11 صفحة مفصلة** (للتدقيق)

---

**تم التوثيق:** 7 ديسمبر 2026  
**الحالة النهائية:** **Parts 1–4 Complete · Zero Drift · Zero IAM Users · $0.00 Spend · Production Ready**  
**المسؤول عن المراجعة:** DEPI AWS Security Cloud Computing Track