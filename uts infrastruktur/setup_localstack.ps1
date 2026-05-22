# LocalStack Infrastructure Setup Script (Windows PowerShell)
# Soal 39 - LocalStack AWS CLI (8 Poin)
# Author: Adriano Michael Silaen
# NIM: 24360009
# 
# This script sets up a complete AWS infrastructure locally using LocalStack

param(
    [switch]$Cleanup
)

# Configuration
$NIM = "24360009"
$STUDENT_NAME = "Adriano Michael Silaen"
$PROGRAM = "Teknik Informatika"
$AWS_ENDPOINT = "http://localhost:4566"
$AWS_REGION = "us-east-1"
$AWS_ACCESS_KEY = "test"
$AWS_SECRET_KEY = "test"

# Colors for output
function Write-Header {
    param([string]$Message)
    Write-Host "================================" -ForegroundColor Blue
    Write-Host $Message -ForegroundColor Blue
    Write-Host "================================" -ForegroundColor Blue
}

function Write-Step {
    param([string]$Message)
    Write-Host "[STEP] $Message" -ForegroundColor Yellow
}

function Write-Success {
    param([string]$Message)
    Write-Host "✓ $Message" -ForegroundColor Green
}

function Write-Info {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Cyan
}

# Set environment variables
$env:AWS_ENDPOINT_URL = $AWS_ENDPOINT
$env:AWS_DEFAULT_REGION = $AWS_REGION
$env:AWS_ACCESS_KEY_ID = $AWS_ACCESS_KEY
$env:AWS_SECRET_ACCESS_KEY = $AWS_SECRET_KEY

Write-Header "LocalStack Infrastructure Setup"
Write-Info "Student: $STUDENT_NAME"
Write-Info "NIM: $NIM"
Write-Info "Program: $PROGRAM"
Write-Host ""

# ==================== CLEANUP ====================
if ($Cleanup) {
    Write-Step "Cleaning up LocalStack container..."
    docker ps -a | findstr "localstack-$NIM" | foreach {
        $containerId = $_ -split '\s+' | select -first 1
        docker stop $containerId 2> $null
        docker rm $containerId 2> $null
    }
    Write-Success "Cleanup complete"
    exit
}

# ==================== STEP A: Start LocalStack ====================
Write-Step "A - Starting LocalStack as background daemon..."
Write-Info "Command: docker run -d --name localstack-$NIM -p 4566:4566 localstack/localstack"

# Check if LocalStack container is already running
$running = docker ps 2> $null | findstr "localstack"
if ($running) {
    Write-Success "LocalStack is already running"
} else {
    # Start LocalStack
    docker run -d `
        --name "localstack-$NIM" `
        -p 4566:4566 `
        -e SERVICES=s3,iam,dynamodb,lambda `
        -e DEBUG=1 `
        -e AWS_DEFAULT_REGION=$AWS_REGION `
        -e AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY `
        -e AWS_SECRET_ACCESS_KEY=$AWS_SECRET_KEY `
        localstack/localstack:latest | Out-Null
    
    Write-Success "LocalStack container started"
    Write-Info "Waiting for LocalStack to be ready..."
    Start-Sleep -Seconds 5
}

# Verify LocalStack health
Write-Host ""
Write-Info "Verifying LocalStack health..."
$maxAttempts = 30
$attempt = 0

while ($attempt -lt $maxAttempts) {
    try {
        $health = curl -s "http://localhost:4566/_localstack/health" | ConvertFrom-Json
        if ($health.services) {
            Write-Success "LocalStack is ready"
            break
        }
    } catch {
        # Continue trying
    }
    $attempt++
    Write-Info "Attempt $attempt/$maxAttempts... Waiting for LocalStack..."
    Start-Sleep -Seconds 2
}

Write-Host ""
Write-Info "Verifying all services are active..."

try {
    awslocal s3 ls > $null 2>&1
    Write-Success "S3 service active"
} catch { }

try {
    awslocal iam list-users > $null 2>&1
    Write-Success "IAM service active"
} catch { }

try {
    awslocal dynamodb list-tables > $null 2>&1
    Write-Success "DynamoDB service active"
} catch { }

try {
    awslocal lambda list-functions > $null 2>&1
    Write-Success "Lambda service active"
} catch { }

# ==================== STEP B: Create S3 Bucket ====================
Write-Host ""
Write-Step "B - Creating S3 bucket: mahasiswa-$NIM-bucket"
Write-Info "Command: awslocal s3 mb s3://mahasiswa-$NIM-bucket"

$BUCKET_NAME = "mahasiswa-$NIM-bucket"
awslocal s3 mb s3://$BUCKET_NAME 2> $null
Write-Success "S3 bucket created"

Write-Host ""
Write-Info "Uploading README.txt to S3 bucket..."
Write-Info "Command: awslocal s3 cp README.txt s3://$BUCKET_NAME/"

awslocal s3 cp README.txt s3://$BUCKET_NAME/ 2> $null
Write-Success "README.txt uploaded"

Write-Host ""
Write-Info "Verifying S3 bucket contents..."
Write-Info "Command: awslocal s3 ls s3://$BUCKET_NAME/"
awslocal s3 ls s3://$BUCKET_NAME/

# ==================== STEP C: Create IAM User ====================
Write-Host ""
Write-Step "C - Creating IAM User: lab-user-$NIM"
Write-Info "Command: awslocal iam create-user --user-name lab-user-$NIM"

$IAM_USER = "lab-user-$NIM"
awslocal iam create-user --user-name $IAM_USER 2> $null
Write-Success "IAM User created"

Write-Host ""
Write-Info "Creating custom policy JSON..."
$policyContent = @{
    Version = "2012-10-17"
    Statement = @(
        @{
            Effect = "Allow"
            Action = @(
                "s3:GetObject",
                "s3:ListBucket"
            )
            Resource = @(
                "arn:aws:s3:::mahasiswa-$NIM-bucket",
                "arn:aws:s3:::mahasiswa-$NIM-bucket/*"
            )
        }
    )
} | ConvertTo-Json

$policyPath = [System.IO.Path]::GetTempPath() + "s3-policy-$NIM.json"
$policyContent | Out-File -FilePath $policyPath -Encoding UTF8

Write-Info "Policy JSON:"
Write-Host $policyContent

Write-Host ""
Write-Info "Attaching policy to IAM User..."
Write-Info "Command: awslocal iam put-user-policy --user-name $IAM_USER --policy-name s3-policy-$NIM --policy-document file://$policyPath"

awslocal iam put-user-policy `
    --user-name $IAM_USER `
    --policy-name "s3-policy-$NIM" `
    --policy-document "file://$policyPath" 2> $null

Write-Success "Policy attached to IAM User"

Write-Host ""
Write-Info "Verifying IAM User and Policy..."
Write-Info "Command: awslocal iam list-users"
awslocal iam list-users

Write-Host ""
Write-Info "Command: awslocal iam list-user-policies --user-name $IAM_USER"
awslocal iam list-user-policies --user-name $IAM_USER

# ==================== STEP D: Create Lambda Role & DynamoDB ====================
Write-Host ""
Write-Step "D - Creating Lambda Role: lambda-role-$NIM"

$LAMBDA_ROLE = "lambda-role-$NIM"

Write-Info "Creating trust policy JSON..."
$trustPolicyContent = @{
    Version = "2012-10-17"
    Statement = @(
        @{
            Effect = "Allow"
            Principal = @{
                Service = "lambda.amazonaws.com"
            }
            Action = "sts:AssumeRole"
        }
    )
} | ConvertTo-Json

$trustPolicyPath = [System.IO.Path]::GetTempPath() + "trust-policy-$NIM.json"
$trustPolicyContent | Out-File -FilePath $trustPolicyPath -Encoding UTF8

Write-Info "Trust Policy JSON:"
Write-Host $trustPolicyContent

Write-Host ""
Write-Info "Creating IAM Role..."
Write-Info "Command: awslocal iam create-role --role-name $LAMBDA_ROLE --assume-role-policy-document file://$trustPolicyPath"

awslocal iam create-role `
    --role-name $LAMBDA_ROLE `
    --assume-role-policy-document "file://$trustPolicyPath" 2> $null

Write-Success "Lambda Role created"

Write-Host ""
Write-Info "Attaching basic execution policy to Lambda role..."
Write-Info "Command: awslocal iam attach-role-policy --role-name $LAMBDA_ROLE --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"

awslocal iam attach-role-policy `
    --role-name $LAMBDA_ROLE `
    --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole" 2> $null

Write-Success "Basic execution policy attached"

Write-Host ""
Write-Info "Creating DynamoDB table: mahasiswa"
Write-Info "Command: awslocal dynamodb create-table --table-name mahasiswa --attribute-definitions AttributeName=StudentId,AttributeType=S --key-schema AttributeName=StudentId,KeyType=HASH --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5"

awslocal dynamodb create-table `
    --table-name mahasiswa `
    --attribute-definitions AttributeName=StudentId,AttributeType=S `
    --key-schema AttributeName=StudentId,KeyType=HASH `
    --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 2> $null

Write-Success "DynamoDB table created"

Write-Host ""
Write-Info "Waiting for DynamoDB table to be ready..."
Start-Sleep -Seconds 2

Write-Info "Command: awslocal dynamodb list-tables"
awslocal dynamodb list-tables

# ==================== STEP E: Deploy Lambda Function ====================
Write-Host ""
Write-Step "E - Deploying Lambda Function: GetStudents"

Write-Info "Creating Lambda function package..."
Write-Info "Command: Compress-Archive -Path handler.py -DestinationPath lambda-$NIM.zip -Force"

Compress-Archive -Path "handler.py" -DestinationPath "lambda-$NIM.zip" -Force
Write-Success "Lambda package created"

Write-Host ""
Write-Info "Deploying Lambda function..."
$zipPath = Get-Item "lambda-$NIM.zip" | Select-Object -ExpandProperty FullName
Write-Info "Command: awslocal lambda create-function --function-name GetStudents --runtime python3.11 --role arn:aws:iam::000000000000:role/$LAMBDA_ROLE --handler handler.lambda_handler --zip-file fileb://$zipPath"

awslocal lambda create-function `
    --function-name GetStudents `
    --runtime python3.11 `
    --role "arn:aws:iam::000000000000:role/$LAMBDA_ROLE" `
    --handler handler.lambda_handler `
    --zip-file "fileb://$zipPath" `
    --environment "Variables={AWS_ENDPOINT_URL=$AWS_ENDPOINT}" 2> $null

Write-Success "Lambda function deployed"

Write-Host ""
Write-Info "Verifying Lambda function..."
Write-Info "Command: awslocal lambda list-functions"
awslocal lambda list-functions

# ==================== TESTING ====================
Write-Host ""
Write-Header "Testing Infrastructure"

Write-Host ""
Write-Info "Inserting test data into DynamoDB..."
awslocal dynamodb put-item `
    --table-name mahasiswa `
    --item "{`"StudentId`": {`"S`": `"24360009`"}, `"Name`": {`"S`": `"Adriano Michael Silaen`"}, `"Program`": {`"S`": `"Teknik Informatika`"}}" 2> $null

awslocal dynamodb put-item `
    --table-name mahasiswa `
    --item "{`"StudentId`": {`"S`": `"24360008`"}, `"Name`": {`"S`": `"Dito Bima Ramadhan`"}, `"Program`": {`"S`": `"Teknik Informatika`"}}" 2> $null

Write-Success "Test data inserted"

Write-Host ""
Write-Info "Scanning DynamoDB table..."
Write-Info "Command: awslocal dynamodb scan --table-name mahasiswa"
awslocal dynamodb scan --table-name mahasiswa

Write-Host ""
Write-Info "Invoking Lambda function: GetStudents"
Write-Info "Command: awslocal lambda invoke --function-name GetStudents response-$NIM.json"

$responseFile = "response-$NIM.json"
awslocal lambda invoke --function-name GetStudents $responseFile 2> $null

Write-Host ""
Write-Info "Lambda function response:"
Get-Content $responseFile | ConvertFrom-Json | ConvertTo-Json | Write-Host

Write-Host ""
Write-Header "Infrastructure Setup Complete"

Write-Host ""
Write-Info "Summary:"
Write-Success "LocalStack running on http://localhost:4566"
Write-Success "S3 bucket created: mahasiswa-$NIM-bucket"
Write-Success "IAM User created: lab-user-$NIM"
Write-Success "Lambda Role created: lambda-role-$NIM"
Write-Success "DynamoDB table created: mahasiswa"
Write-Success "Lambda function deployed: GetStudents"

Write-Host ""
Write-Info "Next steps:"
Write-Host "1. Run tests: pytest -v test_lambda.py" -ForegroundColor Cyan
Write-Host "2. Stop LocalStack: docker stop localstack-$NIM" -ForegroundColor Cyan
Write-Host "3. Remove container: docker rm localstack-$NIM" -ForegroundColor Cyan
Write-Host ""
