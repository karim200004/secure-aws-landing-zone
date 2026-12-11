# ROWAD — Quick Reference Card
## للمرجعية السريعة بعد انتهاء الوصول للحساب

---

### 🔑 الحسابات الأساسية

| دور | Account ID | Name | Email Alias |
|-----|------------|------|-------------|
| **Management** | `454911205192` | hackerlevel0x01 | Ahmed.attia.my@gmail.com |
| **Log Archive** | `842843772392` | ROWAD-Security-Log-Archive | Ahmed.attia.my+logarchive@gmail.com |
| **Security Tooling** | `590132201685` | ROWAD-Security-Tooling | Ahmed.attia.my+tooling@gmail.com |
| **Infra Shared** | `298791239976` | ROWAD-Infra-Shared-Services | Ahmed.attia.my+infra@gmail.com |
| **Workloads Prod** | `930088281257` | ROWAD-Workloads-Prod | Ahmed.attia.my+prod@gmail.com |
| **Workloads Dev** | `672281861997` | ROWAD-Workloads-Dev | Ahmed.attia.my+dev@gmail.com |
| **Sandbox** | `406387603361` | ROWAD-Sandbox | Ahmed.attia.my+sandbox@gmail.com |

**Organization ID:** `o-2qxrshsc7f` (All Features)  
**Region:** `us-east-1`  
**Identity Center URL:** `https://d-906669f982.awsapps.com/start`

---

### ⚡ إجراءات فورية (قبل 4 ديسمبر)

| # | إجراء | أين | وقت |
|---|--------|-----|------|
| 1 | **تأكيد SNS** | بريد `Ahmed.attia.my@gmail.com` → موضوع "AWS Notification - Subscription Confirmation" | 5 мин |
| 2 | **Root MFA × 6** | Console → كل Account ID أعلاه → Root → Forgot password → Reset → MFA | 30-45 мин |
| 3 | **Screenshots** | `screenshots/README.md` checklist | 20-30 мин |

---

### 🚨 إنذارات متوقعة (طبيعية)

| Alarm | Status | سبب |
|-------|--------|-----|
| `lz-root-usage` | ALARM | أنشطة root أثناء الإعداد |
| `lz-iam-policy-changes` | ALARM | حذف bootstrap user |

> **ستعود OK تلقائياً** بعد توقف أنشطة root/IAM.

---

### 💰 التكلفة

| Phase | Monthly |
|-------|---------|
| **الآن** | **$0.00** |
| بعد تجارب GD/Hub/Config (30 يوم) | ~$9–11 |
| بعد خطة التصفير | ~$1 (KMS فقط) |

**Budget:** $1 (تنبيه فقط، ليس سقفاً)

---

### 🔧 إذا احتجت Terraform مستقبلاً

```bash
# 1. Root login → IAM → Create user: lz-bootstrap-admin
# 2. Attach: AdministratorAccess
# 3. Create access key (CLI)
# 4. محلياً:
aws configure --profile lz-deployer
$env:AWS_PROFILE='lz-deployer'
terraform -chdir=terraform/00-bootstrap plan
# ... باقي stacks
# 5. احذف user والمفتاح بعد الانتهاء
```

---

### 📁 ملفات مهمة للمسار السريع

| ملف | وصف |
|------|------|
| `reports/PROJECT-REVIEW-RECORD.md` | **المراجعة الشاملة الكاملة** |
| `reports/ROWAD-Executive-Infographic.pdf` | صفحة واحدة للإدارة |
| `reports/ROWAD-Presentation.pdf` | 14 شريحة للفريق |
| `reports/ROWAD-Project-Report.pdf` | 11 صفحة تفصيلية |
| `terraform/` | كل الكود (5 stacks + modules) |
| `tests/evidence/part*/verification.txt` | أدلة CLI |
| `screenshots/README.md` | Checklist التسليم |
| `scripts/capture-evidence.ps1` | جمع أدلة (يحتاج admin profile) |

---

### 🎯 نسبة الإنجاز

| Scope | % |
|-------|---|
| **Parts 1–4 (المتفق عليه)** | **100%** ✅ |
| Parts 1–7 (التصميم الأصلي) | 57% |

---

### 📞 دعم مستقبلي

- **Terraform State:** محلي فقط (gitignored) — لا remote state
- **لا توجد IAM Users حالياً** — الوصول فقط عبر Identity Center
- **KMS Key:** لا تحذفه — مطلوب لقراءة logs القديمة
- **S3 Bucket + Trail:** اتركهما — تكلفة pennies، قيمة تدقيق عالية

---

**تاريخ:** 7 ديسمبر 2026  
**الحالة:** Production Ready · Zero Drift · Zero IAM Users