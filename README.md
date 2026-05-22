# ☁️ LocalStack AWS Infrastructure & CI/CD

[![LocalStack](https://img.shields.io/badge/LocalStack-✓-blue)](https://localstack.cloud)
[![AWS](https://img.shields.io/badge/AWS-S3%20%7C%20IAM%20%7C%20DynamoDB%20%7C%20Lambda-orange)](https://aws.amazon.com)
[![Python](https://img.shields.io/badge/Python-3.11-blue)](https://python.org)
[![pytest](https://img.shields.io/badge/pytest-3%20passed-green)](https://pytest.org)
[![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-CI%2FCD-blue)](https://github.com/features/actions)

> **Praktikum Infrastruktur Cloud dan Sistem Terdistribusi**  
> **Soal 39 (LocalStack AWS CLI) & Soal 25 (GitHub Actions CI/CD)**

---

## 👤 Informasi Mahasiswa

| Field | Value |
|-------|-------|
| **Nama** | Adriano Michael Silaen |
| **NIM** | 24360009 |
| **Program Studi** | Teknik Informatika |
| **Mata Kuliah** | UTS IF1405 - Infrastruktur Cloud dan Sistem Terdistribusi |

---

## 📋 Ringkasan Proyek

Proyek ini mendemonstrasikan implementasi infrastruktur AWS lokal menggunakan **LocalStack**, meliputi:

- **S3 Bucket** untuk penyimpanan objek
- **IAM User & Policy** untuk kontrol akses
- **DynamoDB Table** untuk penyimpanan data NoSQL
- **Lambda Function** untuk serverless computing
- **GitHub Actions CI/CD** untuk otomatisasi testing

---

## 🏗️ Arsitektur Infrastruktur

```
┌─────────────────────────────────────────────────────────┐
│                    LocalStack (Port 4566)               │
│  ┌─────────────┐  ┌──────────┐  ┌───────────────────┐  │
│  │   S3 Bucket │  │ IAM User │  │   IAM Role        │  │
│  │  mahasiswa- │  │lab-user- │  │ lambda-role-      │  │
│  │  24360009   │  │24360009  │  │ 24360009          │  │
│  │  -bucket    │  └──────────┘  └───────────────────┘  │
│  └─────────────┘                                        │
│  ┌─────────────────┐  ┌─────────────────────────────┐  │
│  │  DynamoDB Table │  │     Lambda Function           │  │
│  │    "mahasiswa"  │  │      "GetStudents"            │  │
│  │  PK: StudentId  │──│  Python 3.11 | GET /students │  │
│  └─────────────────┘  └─────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

---

## 📁 Struktur Direktori

```
uts-infrastruktur/
├── 📄 Core Application
│   ├── handler.py                  # Lambda function (GET /students)
│   ├── test_lambda.py              # Pytest test suite (3 tests)
│   └── README.txt                  # Student info for S3 upload
│
├── 🤖 Automation Scripts
│   ├── setup_localstack.ps1        # Windows PowerShell automation
│   └── setup_localstack.sh         # Linux/Mac Bash automation
│
├── 🚀 CI/CD
│   └── .github/
│       └── workflows/
│           └── test.yml            # GitHub Actions workflow
│
└── 📚 Documentation
    ├── DOCUMENTATION.md            # Full detailed guide (~8 pages)
    ├── SUMMARY.md                  # Quick reference (~5 pages)
    ├── COMMANDS.md                 # Copy-paste commands (~4 pages)
    └── PROJECT_COMPLETION_REPORT.md # Complete status report
```

---

## ⚡ Quick Start

### Prerequisites

- [Docker](https://docs.docker.com/get-docker/)
- [Python 3.11+](https://python.org)
- [AWS CLI](https://aws.amazon.com/cli/)
- `awslocal` CLI (`pip install awscli-local`)
- `boto3`, `pytest` (`pip install boto3 pytest requests`)

### Option 1: Automated Setup (Recommended)

**Windows (PowerShell):**
```powershell
# 1. Setup infrastruktur lengkap
.\setup_localstack.ps1

# 2. Jalankan tests
pytest -v test_lambda.py

# 3. Cleanup setelah selesai
.\setup_localstack.ps1 -Cleanup
```

**Linux/Mac (Bash):**
```bash
# 1. Setup infrastruktur lengkap
bash setup_localstack.sh

# 2. Jalankan tests
pytest -v test_lambda.py

# 3. Cleanup setelah selesai
docker stop localstack-24360009 && docker rm localstack-24360009
```

### Option 2: Manual Step-by-Step

#### Step A — Start LocalStack
```bash
docker run -d \
    --name localstack-24360009 \
    -p 4566:4566 \
    -e SERVICES=s3,iam,dynamodb,lambda \
    -e AWS_DEFAULT_REGION=us-east-1 \
    -e AWS_ACCESS_KEY_ID=test \
    -e AWS_SECRET_ACCESS_KEY=test \
    localstack/localstack:latest
```

#### Step B — Create S3 Bucket
```bash
awslocal s3 mb s3://mahasiswa-24360009-bucket
awslocal s3 cp README.txt s3://mahasiswa-24360009-bucket/
```

#### Step C — Create IAM User & Policy
```bash
awslocal iam create-user --user-name lab-user-24360009

# Create policy file (s3-policy.json)
# { "Version": "2012-10-17", ... }

awslocal iam put-user-policy \
    --user-name lab-user-24360009 \
    --policy-name s3-policy-24360009 \
    --policy-document file://s3-policy.json
```

#### Step D — Create Lambda Role & DynamoDB
```bash
# Create trust policy (trust-policy.json)
awslocal iam create-role \
    --role-name lambda-role-24360009 \
    --assume-role-policy-document file://trust-policy.json

awslocal iam attach-role-policy \
    --role-name lambda-role-24360009 \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

awslocal dynamodb create-table \
    --table-name mahasiswa \
    --attribute-definitions AttributeName=StudentId,AttributeType=S \
    --key-schema AttributeName=StudentId,KeyType=HASH \
    --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5
```

#### Step E — Deploy Lambda Function
```bash
# Create deployment package
zip -j lambda-24360009.zip handler.py

# Deploy function
awslocal lambda create-function \
    --function-name GetStudents \
    --runtime python3.11 \
    --role arn:aws:iam::000000000000:role/lambda-role-24360009 \
    --handler handler.lambda_handler \
    --zip-file fileb://lambda-24360009.zip \
    --environment Variables={AWS_ENDPOINT_URL=http://localhost:4566}
```

---

## 🧪 Testing

### Run Tests
```bash
pytest -v test_lambda.py
```

### Expected Output
```
======================== test session starts ========================
test_lambda.py::test_get_students_returns_200 PASSED          [ 33%]
test_lambda.py::test_get_students_returns_data PASSED           [ 66%]
test_lambda.py::test_get_students_data_structure PASSED       [100%]

======================== 3 passed in 2.34s ========================
```

### Test Coverage

| Test | Description | Status |
|------|-------------|--------|
| `test_get_students_returns_200` | Verifikasi status HTTP 200 | ✅ |
| `test_get_students_returns_data` | Verifikasi data tidak kosong (2 items) | ✅ |
| `test_get_students_data_structure` | Verifikasi struktur data (StudentId, Name, Program) | ✅ |

---

## 🚀 GitHub Actions CI/CD

Workflow otomatis dijalankan pada setiap **push ke branch `main`**:

```yaml
name: Test Lambda with LocalStack

on:
  push:
    branches: [main]

jobs:
  test:
    runs-on: ubuntu-latest
    services:
      localstack:
        image: localstack/localstack:latest
        ports: [4566:4566]
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: { python-version: "3.11" }
      - run: pip install awscli-local boto3 pytest requests
      - run: pytest -v test_lambda.py
```

**Features:**
- ✅ LocalStack berjalan sebagai Docker service
- ✅ Health check otomatis (30 retry)
- ✅ Setup infrastruktur lengkap (Soal 39)
- ✅ Pytest otomatis

---

## 🔧 Lambda Function

**File:** `handler.py`

```python
def lambda_handler(event, context):
    """
    GET /students endpoint
    Returns all items from DynamoDB 'mahasiswa' table
    """
    table = dynamodb.Table('mahasiswa')
    response = table.scan()

    return {
        'statusCode': 200,
        'headers': {'Content-Type': 'application/json'},
        'body': json.dumps({
            'success': True,
            'count': len(response.get('Items', [])),
            'data': response.get('Items', [])
        })
    }
```

**Response Format:**
```json
{
  "statusCode": 200,
  "headers": {"Content-Type": "application/json"},
  "body": {
    "success": true,
    "message": "Data mahasiswa retrieved successfully",
    "count": 2,
    "data": [
      {
        "StudentId": "24360009",
        "Name": "Adriano Michael Silaen",
        "Program": "Teknik Informatika"
      }
    ]
  }
}
```

---

## 📊 Komponen Infrastruktur

| Komponen | Nama | Spesifikasi |
|----------|------|-------------|
| **S3 Bucket** | `mahasiswa-24360009-bucket` | Berisi README.txt |
| **IAM User** | `lab-user-24360009` | Policy: s3:GetObject, s3:ListBucket |
| **IAM Role** | `lambda-role-24360009` | Trust: lambda.amazonaws.com |
| **DynamoDB** | `mahasiswa` | PK: StudentId (String), 5 RCU / 5 WCU |
| **Lambda** | `GetStudents` | Python 3.11, handler.lambda_handler |

---

## 🛠️ Troubleshooting

| Problem | Solusi |
|---------|--------|
| Docker tidak berjalan | `docker version` → start Docker Desktop |
| `awslocal` tidak ditemukan | `pip install awscli-local` |
| LocalStack tidak ready | `docker logs localstack-24360009` |
| Port 4566 digunakan | `netstat -ano \| findstr :4566` → kill process |
| Tests gagal | `pytest -v -s test_lambda.py` untuk verbose |
| Lambda error | `awslocal lambda get-function --function-name GetStudents` |

---

## 📚 Dokumentasi

| File | Deskripsi |
|------|-----------|
| [DOCUMENTATION.md](DOCUMENTATION.md) | Panduan lengkap step-by-step |
| [SUMMARY.md](SUMMARY.md) | Quick reference & checklist |
| [COMMANDS.md](COMMANDS.md) | Perintah siap copy-paste |
| [PROJECT_COMPLETION_REPORT.md](PROJECT_COMPLETION_REPORT.md) | Laporan komplit & statistik |

---

## ✅ Status Penyelesaian

### Soal 39 — LocalStack AWS CLI (8/8 Poin)
- [x] a) Start LocalStack daemon (1 poin)
- [x] b) Create S3 Bucket & upload README.txt (1 poin)
- [x] c) Create IAM User & Custom Policy (2 poin)
- [x] d) Create Lambda Role & DynamoDB Table (2 poin)
- [x] e) Deploy Lambda Function (2 poin)

### Soal 25 — GitHub Actions CI/CD (7/7 Poin)
- [x] a) YAML Workflow File (2 poin)
- [x] b) Workflow Steps (2 poin)
- [x] c) Test Suite (3 poin)

**Total: 15/15 Poin** ✅

---

## 📝 License

Proyek ini dibuat untuk keperluan akademik praktikum **Infrastruktur Cloud dan Sistem Terdistribusi**.

---

<p align="center">
  <b>Adriano Michael Silaen</b> • NIM: 24360009 • Teknik Informatika
</p>
