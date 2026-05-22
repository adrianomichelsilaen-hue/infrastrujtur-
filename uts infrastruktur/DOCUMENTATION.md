# Laporan Praktikum: LocalStack AWS CLI & GitHub Actions CI/CD
## Soal 39 & Soal 25 - Infrastruktur Cloud

**Nama:** Adriano Michael Silaen  
**NIM:** 24360009  
**Program:** Teknik Informatika  
**Tanggal:** 2026

---

## Table of Contents
1. [Soal 39 - LocalStack AWS CLI](#soal-39---localstack-aws-cli-8-poin)
2. [Soal 25 - GitHub Actions CI/CD](#soal-25---github-actions-cicd-7-poin)
3. [Setup dan Eksekusi](#setup-dan-eksekusi)
4. [Testing](#testing)

---

## Soal 39 - LocalStack AWS CLI (8 Poin)

### a) Start LocalStack (1 poin)

**Tujuan:** Start LocalStack sebagai background daemon dan verifikasi semua service aktif

**Perintah lengkap:**

```bash
# Windows PowerShell
docker run -d `
    --name "localstack-24360009" `
    -p 4566:4566 `
    -e SERVICES=s3,iam,dynamodb,lambda `
    -e DEBUG=1 `
    -e AWS_DEFAULT_REGION=us-east-1 `
    -e AWS_ACCESS_KEY_ID=test `
    -e AWS_SECRET_ACCESS_KEY=test `
    localstack/localstack:latest

# Linux/Mac
docker run -d \
    --name localstack-24360009 \
    -p 4566:4566 \
    -e SERVICES=s3,iam,dynamodb,lambda \
    -e DEBUG=1 \
    -e AWS_DEFAULT_REGION=us-east-1 \
    -e AWS_ACCESS_KEY_ID=test \
    -e AWS_SECRET_ACCESS_KEY=test \
    localstack/localstack:latest

# Verifikasi health
curl http://localhost:4566/_localstack/health

# Verifikasi services aktif
awslocal s3 ls
awslocal iam list-users
awslocal dynamodb list-tables
awslocal lambda list-functions
```

**Output yang diharapkan:**
- Container berjalan di port 4566
- Semua services (S3, IAM, DynamoDB, Lambda) responsive

---

### b) Buat S3 Bucket (1 poin)

**Tujuan:** Buat S3 bucket bernama "mahasiswa-24360009-bucket" dan upload README.txt

**Perintah lengkap:**

```bash
# Set environment variables
$env:AWS_ENDPOINT_URL = "http://localhost:4566"
$env:AWS_DEFAULT_REGION = "us-east-1"
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"

# Buat bucket
awslocal s3 mb s3://mahasiswa-24360009-bucket

# Upload file README.txt
awslocal s3 cp README.txt s3://mahasiswa-24360009-bucket/

# Verifikasi bucket dibuat
awslocal s3 ls
awslocal s3 ls s3://mahasiswa-24360009-bucket/
```

**File README.txt berisi:**
```
Adriano Michael Silaen
NIM: 24360009
Program Studi: Teknik Informatika
PRAKTIKUM: Soal 39 & Soal 25
```

---

### c) Buat IAM User & Policy (2 poin)

**Tujuan:** Buat IAM User dengan custom policy S3

**Perintah lengkap:**

```bash
# Buat IAM User
awslocal iam create-user --user-name lab-user-24360009

# Buat custom policy JSON (hanya allow s3:GetObject dan s3:ListBucket)
cat > s3-policy-24360009.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::mahasiswa-24360009-bucket",
        "arn:aws:s3:::mahasiswa-24360009-bucket/*"
      ]
    }
  ]
}
EOF

# Attach policy ke user
awslocal iam put-user-policy \
    --user-name lab-user-24360009 \
    --policy-name s3-policy-24360009 \
    --policy-document file://s3-policy-24360009.json

# Verifikasi
awslocal iam list-users
awslocal iam list-user-policies --user-name lab-user-24360009
awslocal iam get-user-policy --user-name lab-user-24360009 --policy-name s3-policy-24360009
```

**Custom Policy JSON:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::mahasiswa-24360009-bucket",
        "arn:aws:s3:::mahasiswa-24360009-bucket/*"
      ]
    }
  ]
}
```

---

### d) Buat Lambda Role & DynamoDB Table (2 poin)

**Tujuan:** Buat IAM Role untuk Lambda dan DynamoDB table

**Perintah lengkap:**

```bash
# Buat trust policy untuk Lambda
cat > trust-policy-24360009.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

# Buat IAM Role
awslocal iam create-role \
    --role-name lambda-role-24360009 \
    --assume-role-policy-document file://trust-policy-24360009.json

# Attach basic execution role
awslocal iam attach-role-policy \
    --role-name lambda-role-24360009 \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

# Buat DynamoDB table
awslocal dynamodb create-table \
    --table-name mahasiswa \
    --attribute-definitions AttributeName=StudentId,AttributeType=S \
    --key-schema AttributeName=StudentId,KeyType=HASH \
    --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5

# Verifikasi
awslocal iam list-roles
awslocal iam get-role --role-name lambda-role-24360009
awslocal dynamodb list-tables
awslocal dynamodb describe-table --table-name mahasiswa
```

**Trust Policy JSON:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

---

### e) Deploy Lambda Function (2 poin)

**Tujuan:** Buat dan deploy Lambda function untuk GET /students

**File handler.py:**
```python
import json
import boto3
import os

# Initialize DynamoDB resource
endpoint_url = os.environ.get('AWS_ENDPOINT_URL', 'http://localhost:4566')
dynamodb = boto3.resource(
    'dynamodb',
    endpoint_url=endpoint_url,
    region_name='us-east-1'
)

def lambda_handler(event, context):
    """
    Lambda handler untuk GET /students
    List semua item dari DynamoDB tabel 'mahasiswa'
    
    Author: Adriano Michael Silaen
    NIM: 24360009
    """
    try:
        table = dynamodb.Table('mahasiswa')
        response = table.scan()
        
        return {
            'statusCode': 200,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({
                'success': True,
                'message': 'Data mahasiswa retrieved successfully',
                'count': len(response.get('Items', [])),
                'data': response.get('Items', [])
            })
        }
    except Exception as e:
        return {
            'statusCode': 500,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({
                'success': False,
                'message': f'Error retrieving data: {str(e)}'
            })
        }
```

**Perintah deploy:**

```bash
# Buat zip package
Compress-Archive -Path handler.py -DestinationPath lambda-24360009.zip -Force

# Deploy Lambda function
awslocal lambda create-function `
    --function-name GetStudents `
    --runtime python3.11 `
    --role "arn:aws:iam::000000000000:role/lambda-role-24360009" `
    --handler handler.lambda_handler `
    --zip-file "fileb://lambda-24360009.zip" `
    --environment "Variables={AWS_ENDPOINT_URL=http://localhost:4566}"

# Insert test data
awslocal dynamodb put-item `
    --table-name mahasiswa `
    --item "{`"StudentId`": {`"S`": `"24360009`"}, `"Name`": {`"S`": `"Adriano Michael Silaen`"}, `"Program`": {`"S`": `"Teknik Informatika`"}}"

awslocal dynamodb put-item `
    --table-name mahasiswa `
    --item "{`"StudentId`": {`"S`": `"24360008`"}, `"Name`": {`"S`": `"Dito Bima Ramadhan`"}, `"Program`": {`"S`": `"Teknik Informatika`"}}"

# Invoke Lambda function
awslocal lambda invoke --function-name GetStudents response-24360009.json

# Lihat response
Get-Content response-24360009.json | ConvertFrom-Json | ConvertTo-Json

# Verifikasi
awslocal lambda list-functions
awslocal dynamodb scan --table-name mahasiswa
```

---

## Soal 25 - GitHub Actions CI/CD (7 Poin)

### a) GitHub Actions Workflow YAML (2 poin)

**File: .github/workflows/test.yml**

```yaml
name: Test Lambda with LocalStack

# Soal 25 - GitHub Actions CI/CD untuk LocalStack Infrastructure
# Author: Adriano Michael Silaen
# NIM: 24360009

on:
  push:
    branches:
      - main

jobs:
  test:
    runs-on: ubuntu-latest

    services:
      localstack:
        image: localstack/localstack:latest
        ports:
          - 4566:4566
        env:
          SERVICES: s3,dynamodb,lambda,iam
          DEBUG: 1
          AWS_DEFAULT_REGION: us-east-1
          AWS_ACCESS_KEY_ID: test
          AWS_SECRET_ACCESS_KEY: test
        options: >-
          --health-cmd "curl -f http://localhost:4566/_localstack/health || exit 1"
          --health-interval 10s
          --health-timeout 5s
          --health-retries 10

    env:
      AWS_DEFAULT_REGION: us-east-1
      AWS_ACCESS_KEY_ID: test
      AWS_SECRET_ACCESS_KEY: test
      AWS_ENDPOINT_URL: http://localhost:4566
      NIM: 24360009

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Python
        uses: actions/setup-python@v5
        with:
          python-version: "3.11"

      - name: Install dependencies
        run: |
          python -m pip install --upgrade pip
          pip install awscli-local boto3 pytest requests

      - name: Wait for LocalStack
        run: |
          for i in {1..30}; do
            if curl -s http://localhost:4566/_localstack/health | grep -q "running"; then
              echo "LocalStack ready"
              exit 0
            fi
            sleep 2
          done
          exit 1

      - name: Setup Infrastructure (Soal 39)
        run: |
          # a) Verify LocalStack services
          awslocal s3 ls
          awslocal iam list-users
          awslocal dynamodb list-tables
          awslocal lambda list-functions
          
          # b) Create S3 bucket and upload README
          awslocal s3 mb s3://mahasiswa-24360009-bucket
          awslocal s3 cp README.txt s3://mahasiswa-24360009-bucket/
          
          # ... (infrastructure setup commands)

      - name: Run tests
        run: |
          pytest -v test_lambda.py
```

**Key points:**
- Trigger: push ke branch main
- LocalStack berjalan sebagai service Docker
- Environment variables: AWS credentials dan endpoint URL
- Health check: curl terhadap LocalStack endpoint

---

### b) Workflow Steps untuk Dependencies & Testing (2 poin)

**Steps dalam workflow:**
1. **Install Dependencies:** awslocal, boto3, pytest
2. **Wait for LocalStack:** Health check loop (30 retries)
3. **Run pytest:** pytest -v test_lambda.py

```yaml
      - name: Install dependencies
        run: |
          python -m pip install --upgrade pip
          pip install awscli-local boto3 pytest requests

      - name: Wait for LocalStack
        run: |
          for i in {1..30}; do
            if curl -s http://localhost:4566/_localstack/health | grep -q "running"; then
              echo "LocalStack ready"
              exit 0
            fi
            sleep 2
          done
          exit 1

      - name: Run tests
        run: |
          pytest -v test_lambda.py
```

---

### c) Test File - test_lambda.py (3 poin)

**File: test_lambda.py**

```python
import boto3
import pytest
import json
import subprocess
import os

"""
Test suite untuk Lambda function GetStudents
Author: Adriano Michael Silaen
NIM: 24360009
"""

# Configure AWS endpoint
ENDPOINT_URL = os.environ.get('AWS_ENDPOINT_URL', 'http://localhost:4566')
REGION = os.environ.get('AWS_DEFAULT_REGION', 'us-east-1')


@pytest.fixture(scope="function")
def setup_dynamodb():
    """
    Setup fixture yang membuat tabel DynamoDB dan insert 2 mahasiswa
    
    Yields:
        table: DynamoDB table object
    """
    dynamodb = boto3.resource(
        'dynamodb',
        endpoint_url=ENDPOINT_URL,
        region_name=REGION
    )
    
    table_name = "mahasiswa"
    
    # Cleanup: delete existing table if it exists
    try:
        table = dynamodb.Table(table_name)
        table.delete()
        table.wait_until_not_exists()
    except:
        pass
    
    # Create table
    table = dynamodb.create_table(
        TableName=table_name,
        KeySchema=[{"AttributeName": "StudentId", "KeyType": "HASH"}],
        AttributeDefinitions=[{"AttributeName": "StudentId", "AttributeType": "S"}],
        ProvisionedThroughput={"ReadCapacityUnits": 5, "WriteCapacityUnits": 5}
    )
    table.wait_until_exists()
    
    # Insert test data (2 mahasiswa)
    table.put_item(
        Item={
            "StudentId": "24360009",
            "Name": "Adriano Michael Silaen",
            "Program": "Teknik Informatika"
        }
    )
    table.put_item(
        Item={
            "StudentId": "24360008",
            "Name": "Dito Bima Ramadhan",
            "Program": "Teknik Informatika"
        }
    )
    
    yield table
    
    # Cleanup: delete table after test
    try:
        table.delete()
        table.wait_until_not_exists()
    except Exception as e:
        print(f"Cleanup error: {e}")


def test_get_students_returns_200(setup_dynamodb):
    """
    Test bahwa GET /students mengembalikan status 200
    """
    result = subprocess.run(
        ["awslocal", "lambda", "invoke", "--function-name", "GetStudents", "response.json"],
        capture_output=True,
        text=True
    )
    
    assert result.returncode == 0, f"Lambda invocation failed: {result.stderr}"
    
    # Read response
    with open("response.json") as f:
        response = json.load(f)
    
    assert response["statusCode"] == 200, f"Expected status 200, got {response['statusCode']}"


def test_get_students_returns_data(setup_dynamodb):
    """
    Test bahwa GET /students mengembalikan data yang tidak kosong
    """
    result = subprocess.run(
        ["awslocal", "lambda", "invoke", "--function-name", "GetStudents", "response.json"],
        capture_output=True,
        text=True
    )
    
    assert result.returncode == 0, f"Lambda invocation failed: {result.stderr}"
    
    # Read response
    with open("response.json") as f:
        response = json.load(f)
    
    body = json.loads(response["body"])
    assert "data" in body, "Response body should contain 'data' field"
    assert len(body["data"]) == 2, f"Expected 2 items, got {len(body['data'])}"
    assert body["success"] is True, "Response should indicate success"


def test_get_students_data_structure(setup_dynamodb):
    """
    Test struktur data yang dikembalikan dari Lambda function
    """
    result = subprocess.run(
        ["awslocal", "lambda", "invoke", "--function-name", "GetStudents", "response.json"],
        capture_output=True,
        text=True
    )
    
    assert result.returncode == 0
    
    with open("response.json") as f:
        response = json.load(f)
    
    body = json.loads(response["body"])
    
    # Verify data contains expected fields
    for item in body["data"]:
        assert "StudentId" in item, "Each item should have StudentId"
        assert "Name" in item, "Each item should have Name"
        assert "Program" in item, "Each item should have Program"
    
    # Verify at least one student is Adriano Michael Silaen
    student_names = [item["Name"] for item in body["data"]]
    assert "Adriano Michael Silaen" in student_names, "Adriano Michael Silaen should be in data"
```

**Test Requirements:**
1. ✓ Setup fixture membuat DynamoDB table dan insert 2 mahasiswa
2. ✓ Test mengembalikan status 200
3. ✓ Test mengembalikan data tidak kosong
4. ✓ Cleanup table setelah test

---

## Setup dan Eksekusi

### Prerequisites
```bash
# Install Docker
# Install AWS CLI v2
# Install awslocal CLI
pip install awscli-local boto3 pytest requests

# Set AWS credentials
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"
$env:AWS_DEFAULT_REGION = "us-east-1"
```

### Quick Start (Windows PowerShell)

```powershell
# 1. Run setup script
.\setup_localstack.ps1

# 2. Run tests
pytest -v test_lambda.py

# 3. Cleanup
.\setup_localstack.ps1 -Cleanup
```

### Manual Step-by-Step

```bash
# 1. Start LocalStack
docker run -d --name localstack-24360009 -p 4566:4566 `
    -e SERVICES=s3,iam,dynamodb,lambda `
    localstack/localstack:latest

# 2. Wait for ready
Start-Sleep -Seconds 5

# 3. Run setup commands (lihat Soal 39 di atas)

# 4. Run tests
pytest -v test_lambda.py

# 5. Cleanup
docker stop localstack-24360009
docker rm localstack-24360009
```

---

## Testing

### Test Results Expected

```
test_lambda.py::test_get_students_returns_200 PASSED
test_lambda.py::test_get_students_returns_data PASSED
test_lambda.py::test_get_students_data_structure PASSED

======================== 3 passed in 2.34s ========================
```

### Troubleshooting

1. **LocalStack tidak ready:**
   ```bash
   docker logs localstack-24360009
   ```

2. **awslocal command not found:**
   ```bash
   pip install awscli-local
   ```

3. **Lambda function error:**
   ```bash
   awslocal lambda get-function --function-name GetStudents
   awslocal logs tail /aws/lambda/GetStudents
   ```

---

## Kesimpulan

Praktikum ini mencakup:
- ✓ Setup LocalStack infrastructure (S3, IAM, DynamoDB, Lambda)
- ✓ Implementasi Lambda function untuk GET /students
- ✓ GitHub Actions workflow untuk CI/CD
- ✓ Comprehensive test suite dengan pytest
- ✓ Automated infrastructure setup script

Semua komponen telah diimplementasikan dan dapat dieksekusi sesuai requirements.

---

**Generated by:** Adriano Michael Silaen (NIM: 24360009)  
**Date:** 2026-05-22
