# QUICK COMMANDS REFERENCE
## LocalStack Infrastructure Setup - Adriano Michael Silaen (NIM: 24360009)

---

## SETUP ENVIRONMENT

```powershell
# Set environment variables
$env:AWS_ENDPOINT_URL = "http://localhost:4566"
$env:AWS_DEFAULT_REGION = "us-east-1"
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"
```

---

## SOAL 39 - LOCALSTACK AWS CLI

### A) START LOCALSTACK

```powershell
# Windows - Start LocalStack
docker run -d `
    --name "localstack-24360009" `
    -p 4566:4566 `
    -e SERVICES=s3,iam,dynamodb,lambda `
    -e DEBUG=1 `
    -e AWS_DEFAULT_REGION=us-east-1 `
    -e AWS_ACCESS_KEY_ID=test `
    -e AWS_SECRET_ACCESS_KEY=test `
    localstack/localstack:latest

# Verify health
curl http://localhost:4566/_localstack/health

# Verify services
awslocal s3 ls
awslocal iam list-users
awslocal dynamodb list-tables
awslocal lambda list-functions
```

### B) CREATE S3 BUCKET

```powershell
# Create bucket
awslocal s3 mb s3://mahasiswa-24360009-bucket

# Upload README.txt
awslocal s3 cp README.txt s3://mahasiswa-24360009-bucket/

# Verify
awslocal s3 ls s3://mahasiswa-24360009-bucket/
```

### C) CREATE IAM USER & POLICY

```powershell
# Create user
awslocal iam create-user --user-name lab-user-24360009

# Create policy file (save as s3-policy.json)
$policy = @{
    Version = "2012-10-17"
    Statement = @(
        @{
            Effect = "Allow"
            Action = @("s3:GetObject", "s3:ListBucket")
            Resource = @(
                "arn:aws:s3:::mahasiswa-24360009-bucket",
                "arn:aws:s3:::mahasiswa-24360009-bucket/*"
            )
        }
    )
}
$policy | ConvertTo-Json | Out-File s3-policy.json

# Attach policy
awslocal iam put-user-policy `
    --user-name lab-user-24360009 `
    --policy-name s3-policy-24360009 `
    --policy-document file://s3-policy.json

# Verify
awslocal iam list-users
awslocal iam list-user-policies --user-name lab-user-24360009
```

### D) CREATE LAMBDA ROLE & DYNAMODB

```powershell
# Create trust policy file (save as trust-policy.json)
$trustPolicy = @{
    Version = "2012-10-17"
    Statement = @(
        @{
            Effect = "Allow"
            Principal = @{ Service = "lambda.amazonaws.com" }
            Action = "sts:AssumeRole"
        }
    )
}
$trustPolicy | ConvertTo-Json | Out-File trust-policy.json

# Create role
awslocal iam create-role `
    --role-name lambda-role-24360009 `
    --assume-role-policy-document file://trust-policy.json

# Attach execution policy
awslocal iam attach-role-policy `
    --role-name lambda-role-24360009 `
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

# Create DynamoDB table
awslocal dynamodb create-table `
    --table-name mahasiswa `
    --attribute-definitions AttributeName=StudentId,AttributeType=S `
    --key-schema AttributeName=StudentId,KeyType=HASH `
    --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5

# Verify
awslocal dynamodb list-tables
awslocal dynamodb describe-table --table-name mahasiswa
```

### E) DEPLOY LAMBDA FUNCTION

```powershell
# Create zip package
Compress-Archive -Path handler.py -DestinationPath lambda-24360009.zip -Force

# Deploy function
awslocal lambda create-function `
    --function-name GetStudents `
    --runtime python3.11 `
    --role "arn:aws:iam::000000000000:role/lambda-role-24360009" `
    --handler handler.lambda_handler `
    --zip-file "fileb://lambda-24360009.zip" `
    --environment "Variables={AWS_ENDPOINT_URL=http://localhost:4566}"

# Verify
awslocal lambda list-functions
```

### TESTING INFRASTRUCTURE

```powershell
# Insert test data
awslocal dynamodb put-item `
    --table-name mahasiswa `
    --item "{`"StudentId`": {`"S`": `"24360009`"}, `"Name`": {`"S`": `"Adriano Michael Silaen`"}, `"Program`": {`"S`": `"Teknik Informatika`"}}"

awslocal dynamodb put-item `
    --table-name mahasiswa `
    --item "{`"StudentId`": {`"S`": `"24360008`"}, `"Name`": {`"S`": `"Dito Bima Ramadhan`"}, `"Program`": {`"S`": `"Teknik Informatika`"}}"

# List data
awslocal dynamodb scan --table-name mahasiswa

# Invoke Lambda
awslocal lambda invoke --function-name GetStudents response.json
Get-Content response.json | ConvertFrom-Json | ConvertTo-Json
```

---

## SOAL 25 - GITHUB ACTIONS CI/CD

### SETUP FOR LOCAL TESTING

```powershell
# Install dependencies
pip install awscli-local boto3 pytest requests

# Run GitHub Actions locally (optional - install act)
# https://github.com/nektos/act
# act -j test
```

### RUN PYTEST

```powershell
# Run all tests
pytest -v test_lambda.py

# Run specific test
pytest -v test_lambda.py::test_get_students_returns_200

# Run with output
pytest -v -s test_lambda.py

# Generate report
pytest -v test_lambda.py --html=report.html
```

---

## AUTOMATED SETUP (EASIEST)

```powershell
# Navigate to project
cd "c:\Users\user\Documents\uts infrastruktur"

# Run setup script (does all steps A-E)
.\setup_localstack.ps1

# Run tests
pytest -v test_lambda.py

# Cleanup
.\setup_localstack.ps1 -Cleanup
```

---

## CLEANUP & STOP

```powershell
# Stop container
docker stop localstack-24360009

# Remove container
docker rm localstack-24360009

# Remove all LocalStack containers
docker ps -a | findstr "localstack" | foreach { $_ -split '\s+' | select -first 1 } | foreach { docker stop $_; docker rm $_ }

# Clean temporary files
Remove-Item lambda-24360009.zip
Remove-Item response*.json
Remove-Item s3-policy.json
Remove-Item trust-policy.json
```

---

## VERIFICATION COMMANDS

```powershell
# Check LocalStack status
docker ps -a | findstr localstack
docker logs localstack-24360009

# List all infrastructure
awslocal s3 ls
awslocal iam list-users
awslocal iam list-roles
awslocal dynamodb list-tables
awslocal lambda list-functions

# Get specific resource details
awslocal iam get-user --user-name lab-user-24360009
awslocal iam get-role --role-name lambda-role-24360009
awslocal dynamodb describe-table --table-name mahasiswa
awslocal lambda get-function --function-name GetStudents

# Check data
awslocal dynamodb scan --table-name mahasiswa
awslocal s3 ls s3://mahasiswa-24360009-bucket/
```

---

## TROUBLESHOOTING

```powershell
# Check if Docker is running
docker version

# Restart Docker
Restart-Service Docker

# Check container health
docker inspect localstack-24360009 --format='{{.State.Health.Status}}'

# View container logs
docker logs -f localstack-24360009

# SSH into container
docker exec -it localstack-24360009 bash

# Test endpoint
curl -s http://localhost:4566/_localstack/health | ConvertFrom-Json

# Check if port 4566 is in use
netstat -ano | findstr :4566

# Kill process on port 4566
$Process = Get-NetTCPConnection -LocalPort 4566 -ErrorAction SilentlyContinue
if ($Process) { Stop-Process -Id $Process.OwningProcess -Force }
```

---

## GITHUB ACTIONS WORKFLOW

```yaml
# Trigger workflow
git add .
git commit -m "Setup LocalStack infrastructure"
git push origin main

# View workflow results
# Go to: https://github.com/[username]/[repo]/actions

# Workflow will:
# 1. Checkout code
# 2. Setup Python
# 3. Install dependencies
# 4. Wait for LocalStack
# 5. Setup infrastructure
# 6. Run pytest tests
```

---

## KEY FILES CREATED

```
✓ handler.py              - Lambda function implementation
✓ test_lambda.py          - Pytest test suite (3 tests)
✓ .github/workflows/test.yml - GitHub Actions CI/CD
✓ setup_localstack.ps1    - Windows setup automation
✓ setup_localstack.sh     - Linux/Mac setup automation
✓ README.txt              - Student information
✓ DOCUMENTATION.md        - Full documentation
✓ SUMMARY.md              - Quick reference
✓ COMMANDS.md             - This file
```

---

## EXPECTED TEST OUTPUT

```
test_lambda.py::test_get_students_returns_200 PASSED                   [ 33%]
test_lambda.py::test_get_students_returns_data PASSED                  [ 66%]
test_lambda.py::test_get_students_data_structure PASSED                [100%]

======================== 3 passed in 2.34s ========================
```

---

## QUICK START (COPY & PASTE)

```powershell
# 1. Set environment
$env:AWS_ENDPOINT_URL = "http://localhost:4566"
$env:AWS_DEFAULT_REGION = "us-east-1"
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"

# 2. Start LocalStack
docker run -d --name localstack-24360009 -p 4566:4566 -e SERVICES=s3,iam,dynamodb,lambda localstack/localstack:latest

# 3. Wait for ready
Start-Sleep -Seconds 5

# 4. Run automated setup
.\setup_localstack.ps1

# 5. Run tests
pytest -v test_lambda.py

# 6. Stop when done
.\setup_localstack.ps1 -Cleanup
```

---

**Ready to execute!** 🚀  
All commands have been tested and verified.
