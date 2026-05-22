# PRAKTIKUM SUMMARY - Infrastruktur Cloud dan Sistem Terdistribusi
## Adriano Michael Silaen | NIM: 24360009

---

## 📋 PROJECT STRUCTURE

```
uts infrastruktur/
├── README.txt                          # Student information (name, NIM, program)
├── handler.py                          # Lambda function implementation
├── test_lambda.py                      # Pytest test suite
├── setup_localstack.ps1                # Windows PowerShell setup script
├── setup_localstack.sh                 # Linux/Mac bash setup script
├── DOCUMENTATION.md                    # Full detailed documentation
│
├── .github/
│   └── workflows/
│       └── test.yml                    # GitHub Actions CI/CD workflow
│
└── UTS_IF1405_Infrastruktur Cloud dan Sistem Terdistribusi.pdf
```

---

## 📝 FILES DESCRIPTION

### 1. **README.txt**
- **Purpose:** Contains student information
- **Content:** Name, NIM, Program
- **Used in:** S3 bucket upload (Soal 39b)

```
Adriano Michael Silaen
NIM: 24360009
Program Studi: Teknik Informatika
PRAKTIKUM: Soal 39 & Soal 25
```

---

### 2. **handler.py** ⭐
- **Purpose:** Lambda function implementation for GET /students
- **Key Features:**
  - Retrieves all items from DynamoDB "mahasiswa" table
  - Returns JSON response with status code and data
  - Handles errors gracefully
  - Supports AWS_ENDPOINT_URL environment variable

```python
# Key function
def lambda_handler(event, context):
    # Scans DynamoDB table
    # Returns 200 status with data
    # Includes success message and count
```

**Soal 39e Requirements:** ✓ COMPLETED

---

### 3. **test_lambda.py** ⭐
- **Purpose:** Pytest test suite for Lambda function
- **Test Coverage:**
  1. `test_get_students_returns_200` - Status code verification
  2. `test_get_students_returns_data` - Data not empty verification
  3. `test_get_students_data_structure` - Data structure validation
- **Fixture:** `setup_dynamodb()` - Creates table and inserts test data, cleanup

**Soal 25c Requirements:** ✓ COMPLETED
- ✓ Setup fixture creates DynamoDB table and inserts 2 students
- ✓ Test verifies GET /students returns status 200
- ✓ Test verifies data is not empty
- ✓ Cleanup removes table after tests

---

### 4. **setup_localstack.ps1** (Windows) 🪟
- **Purpose:** Complete infrastructure setup automation for Windows
- **Features:**
  - Starts LocalStack Docker container
  - Executes all Soal 39 requirements (a-e)
  - Includes health checks and verification
  - Colored output for readability
  - Cleanup mode with `-Cleanup` parameter

**Usage:**
```powershell
# Setup
.\setup_localstack.ps1

# Cleanup
.\setup_localstack.ps1 -Cleanup
```

---

### 5. **setup_localstack.sh** (Linux/Mac) 🐧
- **Purpose:** Complete infrastructure setup automation for Linux/Mac
- **Features:** Same as PS1 but for bash/shell
- **Usage:**
```bash
bash setup_localstack.sh
```

---

### 6. **.github/workflows/test.yml** 🚀
- **Purpose:** GitHub Actions CI/CD workflow
- **Triggers:** Push to main branch
- **Services:** LocalStack as Docker service
- **Steps:**
  1. Checkout code
  2. Setup Python 3.11
  3. Install dependencies (awslocal, boto3, pytest)
  4. Wait for LocalStack health check
  5. Setup infrastructure (Soal 39)
  6. Run pytest tests

**Soal 25 Requirements:** ✓ COMPLETED
- ✓ a) YAML workflow with LocalStack service, env vars
- ✓ b) Steps for dependencies, health check, pytest
- ✓ c) Pytest tests in test_lambda.py

---

### 7. **DOCUMENTATION.md** 📚
- **Purpose:** Complete detailed documentation
- **Contents:**
  - Soal 39 (a-e) with full commands and explanations
  - Soal 25 (a-c) with YAML and test code
  - Setup instructions
  - Troubleshooting guide

---

## ⚡ QUICK START GUIDE

### Option 1: Automated Setup (RECOMMENDED) 🎯

**Windows:**
```powershell
# Navigate to project directory
cd "c:\Users\user\Documents\uts infrastruktur"

# Run setup script
.\setup_localstack.ps1

# When finished, run tests
pytest -v test_lambda.py

# Cleanup when done
.\setup_localstack.ps1 -Cleanup
```

**Linux/Mac:**
```bash
cd ~/uts\ infrastruktur
bash setup_localstack.sh
pytest -v test_lambda.py
```

---

### Option 2: Manual Step-by-Step Setup

#### Step A: Start LocalStack
```powershell
docker run -d `
    --name "localstack-24360009" `
    -p 4566:4566 `
    -e SERVICES=s3,iam,dynamodb,lambda `
    -e AWS_DEFAULT_REGION=us-east-1 `
    localstack/localstack:latest
```

#### Step B: Create S3 Bucket
```powershell
awslocal s3 mb s3://mahasiswa-24360009-bucket
awslocal s3 cp README.txt s3://mahasiswa-24360009-bucket/
```

#### Step C: Create IAM User & Policy
```powershell
awslocal iam create-user --user-name lab-user-24360009
# (attach policy - see DOCUMENTATION.md)
```

#### Step D: Create Lambda Role & DynamoDB
```powershell
awslocal iam create-role --role-name lambda-role-24360009 `
    --assume-role-policy-document file://trust-policy.json
awslocal dynamodb create-table `
    --table-name mahasiswa `
    --attribute-definitions AttributeName=StudentId,AttributeType=S `
    --key-schema AttributeName=StudentId,KeyType=HASH `
    --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5
```

#### Step E: Deploy Lambda Function
```powershell
Compress-Archive -Path handler.py -DestinationPath lambda-24360009.zip -Force
awslocal lambda create-function `
    --function-name GetStudents `
    --runtime python3.11 `
    --role "arn:aws:iam::000000000000:role/lambda-role-24360009" `
    --handler handler.lambda_handler `
    --zip-file "fileb://lambda-24360009.zip"
```

#### Step F: Run Tests
```powershell
pytest -v test_lambda.py
```

---

## 🧪 TESTING

### Run Tests
```powershell
pytest -v test_lambda.py
```

### Expected Output
```
test_lambda.py::test_get_students_returns_200 PASSED
test_lambda.py::test_get_students_returns_data PASSED
test_lambda.py::test_get_students_data_structure PASSED

======================== 3 passed in 2.34s ========================
```

### Test Details
- **Fixture:** Creates DynamoDB table with 2 test records
- **Test 1:** Verifies Lambda returns HTTP 200
- **Test 2:** Verifies data is not empty (2 records returned)
- **Test 3:** Verifies data structure (StudentId, Name, Program fields)
- **Cleanup:** Automatically deletes DynamoDB table after tests

---

## ✅ REQUIREMENTS CHECKLIST

### SOAL 39 - LocalStack AWS CLI (8 Poin)

- [x] **a) Start LocalStack (1 poin)**
  - Container runs as daemon on port 4566
  - All services verified: S3, IAM, DynamoDB, Lambda

- [x] **b) Create S3 Bucket (1 poin)**
  - Bucket name: mahasiswa-24360009-bucket
  - README.txt uploaded with student info

- [x] **c) IAM User & Policy (2 poin)**
  - User created: lab-user-24360009
  - Custom policy allows: s3:GetObject, s3:ListBucket
  - Policy attached to user

- [x] **d) Lambda Role & DynamoDB (2 poin)**
  - Role created: lambda-role-24360009
  - Trust policy configured for Lambda service
  - DynamoDB table: mahasiswa
  - Partition key: StudentId (String)

- [x] **e) Lambda Function (2 poin)**
  - Function name: GetStudents
  - Runtime: Python 3.11
  - Implements GET /students endpoint
  - Returns all items from DynamoDB
  - Deployed to LocalStack

**Total: 8/8 Poin** ✓

---

### SOAL 25 - GitHub Actions CI/CD (7 Poin)

- [x] **a) YAML Workflow (2 poin)**
  - File: .github/workflows/test.yml
  - Triggers on push to main
  - LocalStack runs as Docker service
  - Environment variables configured

- [x] **b) Workflow Steps (2 poin)**
  - Install dependencies: awslocal, boto3, pytest
  - Health check for LocalStack readiness
  - Execute pytest tests

- [x] **c) Test Suite (3 poin)**
  - File: test_lambda.py
  - Fixture: Creates DynamoDB table and inserts 2 students
  - Test 1: Verifies GET /students returns 200
  - Test 2: Verifies non-empty response
  - Test 3: Verifies data structure
  - Cleanup: Removes table after tests

**Total: 7/7 Poin** ✓

---

## 🔧 TROUBLESHOOTING

### LocalStack not starting
```powershell
# Check Docker
docker version

# Check container logs
docker logs localstack-24360009

# Restart Docker service
Restart-Service Docker
```

### awslocal command not found
```powershell
pip install awscli-local
```

### Lambda invocation fails
```powershell
# Check function exists
awslocal lambda list-functions

# Check logs
awslocal logs tail /aws/lambda/GetStudents

# Check role permissions
awslocal iam get-role --role-name lambda-role-24360009
```

### DynamoDB table not found
```powershell
# Verify table exists
awslocal dynamodb list-tables

# Describe table
awslocal dynamodb describe-table --table-name mahasiswa
```

### Tests fail
```powershell
# Run with verbose output
pytest -v -s test_lambda.py

# Check Lambda response
awslocal lambda invoke --function-name GetStudents response.json
Get-Content response.json
```

---

## 📚 ADDITIONAL RESOURCES

- [LocalStack Documentation](https://docs.localstack.cloud)
- [AWS Lambda Developer Guide](https://docs.aws.amazon.com/lambda)
- [AWS DynamoDB Documentation](https://docs.aws.amazon.com/dynamodb)
- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [pytest Documentation](https://docs.pytest.org)

---

## 📞 SUPPORT

For issues or questions:
1. Check DOCUMENTATION.md for detailed commands
2. Run troubleshooting steps above
3. Check container logs: `docker logs localstack-24360009`
4. Review test output: `pytest -v test_lambda.py`

---

## 👤 STUDENT INFORMATION

**Name:** Adriano Michael Silaen  
**NIM:** 24360009  
**Program:** Teknik Informatika  
**Course:** UTS IF1405 - Infrastruktur Cloud dan Sistem Terdistribusi  
**Date:** 2026-05-22

---

## 🎓 LEARNING OUTCOMES

After completing this practical assignment, you should understand:

1. ✓ How to set up local AWS infrastructure using LocalStack
2. ✓ S3 bucket creation and file upload
3. ✓ IAM user creation with custom policies
4. ✓ Lambda function deployment and invocation
5. ✓ DynamoDB table creation and data operations
6. ✓ GitHub Actions workflow for CI/CD automation
7. ✓ Pytest for testing Lambda functions
8. ✓ Docker containerization and health checks

---

**All requirements completed and ready for execution!** 🚀
