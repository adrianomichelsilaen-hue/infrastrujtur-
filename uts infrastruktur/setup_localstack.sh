#!/bin/bash

###############################################################################
# LocalStack Infrastructure Setup Script
# Soal 39 - LocalStack AWS CLI (8 Poin)
# Author: Adriano Michael Silaen
# NIM: 24360009
# 
# This script sets up a complete AWS infrastructure locally using LocalStack
###############################################################################

set -e

# Configuration
NIM="24360009"
STUDENT_NAME="Adriano Michael Silaen"
PROGRAM="Teknik Informatika"
AWS_ENDPOINT="http://localhost:4566"
AWS_REGION="us-east-1"
AWS_ACCESS_KEY="test"
AWS_SECRET_KEY="test"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== LocalStack Infrastructure Setup ===${NC}"
echo -e "${BLUE}Student: ${STUDENT_NAME}${NC}"
echo -e "${BLUE}NIM: ${NIM}${NC}"
echo ""

# Export AWS environment variables
export AWS_ENDPOINT_URL=$AWS_ENDPOINT
export AWS_DEFAULT_REGION=$AWS_REGION
export AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY
export AWS_SECRET_ACCESS_KEY=$AWS_SECRET_KEY

# ==================== STEP A: Start LocalStack ====================
echo -e "${YELLOW}[STEP A] Starting LocalStack as background daemon...${NC}"
echo "Command: docker run -d --name localstack-24360009 -p 4566:4566 localstack/localstack"

# Check if LocalStack container is already running
if docker ps | grep -q "localstack"; then
    echo -e "${GREEN}LocalStack is already running${NC}"
else
    # Start LocalStack
    docker run -d \
        --name localstack-24360009 \
        -p 4566:4566 \
        -e SERVICES=s3,iam,dynamodb,lambda \
        -e DEBUG=1 \
        -e AWS_DEFAULT_REGION=$AWS_REGION \
        -e AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY \
        -e AWS_SECRET_ACCESS_KEY=$AWS_SECRET_KEY \
        localstack/localstack:latest
    
    echo -e "${GREEN}LocalStack container started${NC}"
    echo "Waiting for LocalStack to be ready..."
    sleep 5
fi

# Verify LocalStack health
echo ""
echo -e "${YELLOW}Verifying LocalStack health...${NC}"
for i in {1..30}; do
    if curl -s http://localhost:4566/_localstack/health | grep -q '"services"'; then
        echo -e "${GREEN}✓ LocalStack is ready${NC}"
        break
    fi
    echo "Attempt $i/30... Waiting for LocalStack..."
    sleep 2
done

echo ""
echo -e "${YELLOW}Verifying all services are active...${NC}"
awslocal s3 ls && echo -e "${GREEN}✓ S3 service active${NC}"
awslocal iam list-users > /dev/null && echo -e "${GREEN}✓ IAM service active${NC}"
awslocal dynamodb list-tables > /dev/null && echo -e "${GREEN}✓ DynamoDB service active${NC}"
awslocal lambda list-functions > /dev/null && echo -e "${GREEN}✓ Lambda service active${NC}"

# ==================== STEP B: Create S3 Bucket ====================
echo ""
echo -e "${YELLOW}[STEP B] Creating S3 bucket: mahasiswa-${NIM}-bucket${NC}"
echo "Command: awslocal s3 mb s3://mahasiswa-${NIM}-bucket"

BUCKET_NAME="mahasiswa-${NIM}-bucket"
awslocal s3 mb s3://$BUCKET_NAME
echo -e "${GREEN}✓ S3 bucket created${NC}"

echo ""
echo -e "${YELLOW}Uploading README.txt to S3 bucket...${NC}"
echo "Command: awslocal s3 cp README.txt s3://${BUCKET_NAME}/"

awslocal s3 cp README.txt s3://$BUCKET_NAME/
echo -e "${GREEN}✓ README.txt uploaded${NC}"

echo ""
echo -e "${YELLOW}Verifying S3 bucket contents...${NC}"
echo "Command: awslocal s3 ls s3://${BUCKET_NAME}/"
awslocal s3 ls s3://$BUCKET_NAME/

# ==================== STEP C: Create IAM User ====================
echo ""
echo -e "${YELLOW}[STEP C] Creating IAM User: lab-user-${NIM}${NC}"
echo "Command: awslocal iam create-user --user-name lab-user-${NIM}"

IAM_USER="lab-user-${NIM}"
awslocal iam create-user --user-name $IAM_USER
echo -e "${GREEN}✓ IAM User created${NC}"

echo ""
echo -e "${YELLOW}Creating custom policy JSON...${NC}"
cat > /tmp/s3-policy-${NIM}.json << 'EOF'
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

cat /tmp/s3-policy-${NIM}.json
echo ""

echo -e "${YELLOW}Attaching policy to IAM User...${NC}"
echo "Command: awslocal iam put-user-policy --user-name ${IAM_USER} --policy-name s3-policy-${NIM} --policy-document file:///tmp/s3-policy-${NIM}.json"

awslocal iam put-user-policy \
    --user-name $IAM_USER \
    --policy-name "s3-policy-${NIM}" \
    --policy-document file:///tmp/s3-policy-${NIM}.json

echo -e "${GREEN}✓ Policy attached to IAM User${NC}"

echo ""
echo -e "${YELLOW}Verifying IAM User and Policy...${NC}"
echo "Command: awslocal iam list-users"
awslocal iam list-users

echo ""
echo "Command: awslocal iam list-user-policies --user-name ${IAM_USER}"
awslocal iam list-user-policies --user-name $IAM_USER

# ==================== STEP D: Create Lambda Role & DynamoDB ====================
echo ""
echo -e "${YELLOW}[STEP D] Creating Lambda Role: lambda-role-${NIM}${NC}"

LAMBDA_ROLE="lambda-role-${NIM}"

echo -e "${YELLOW}Creating trust policy JSON...${NC}"
cat > /tmp/trust-policy-${NIM}.json << 'EOF'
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

cat /tmp/trust-policy-${NIM}.json
echo ""

echo -e "${YELLOW}Creating IAM Role...${NC}"
echo "Command: awslocal iam create-role --role-name ${LAMBDA_ROLE} --assume-role-policy-document file:///tmp/trust-policy-${NIM}.json"

awslocal iam create-role \
    --role-name $LAMBDA_ROLE \
    --assume-role-policy-document file:///tmp/trust-policy-${NIM}.json

echo -e "${GREEN}✓ Lambda Role created${NC}"

echo ""
echo -e "${YELLOW}Attaching basic execution policy to Lambda role...${NC}"
echo "Command: awslocal iam attach-role-policy --role-name ${LAMBDA_ROLE} --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"

awslocal iam attach-role-policy \
    --role-name $LAMBDA_ROLE \
    --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"

echo -e "${GREEN}✓ Basic execution policy attached${NC}"

echo ""
echo -e "${YELLOW}Creating DynamoDB table: mahasiswa${NC}"
echo "Command: awslocal dynamodb create-table --table-name mahasiswa --attribute-definitions AttributeName=StudentId,AttributeType=S --key-schema AttributeName=StudentId,KeyType=HASH --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5"

awslocal dynamodb create-table \
    --table-name mahasiswa \
    --attribute-definitions AttributeName=StudentId,AttributeType=S \
    --key-schema AttributeName=StudentId,KeyType=HASH \
    --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5

echo -e "${GREEN}✓ DynamoDB table created${NC}"

echo ""
echo -e "${YELLOW}Waiting for DynamoDB table to be ready...${NC}"
sleep 2

echo "Command: awslocal dynamodb list-tables"
awslocal dynamodb list-tables

# ==================== STEP E: Deploy Lambda Function ====================
echo ""
echo -e "${YELLOW}[STEP E] Deploying Lambda Function: GetStudents${NC}"

echo -e "${YELLOW}Creating Lambda function package...${NC}"
echo "Command: zip -j /tmp/lambda-${NIM}.zip handler.py"

zip -j /tmp/lambda-${NIM}.zip handler.py
echo -e "${GREEN}✓ Lambda package created${NC}"

echo ""
echo -e "${YELLOW}Deploying Lambda function...${NC}"
echo "Command: awslocal lambda create-function --function-name GetStudents --runtime python3.11 --role arn:aws:iam::000000000000:role/${LAMBDA_ROLE} --handler handler.lambda_handler --zip-file fileb:///tmp/lambda-${NIM}.zip --environment Variables={AWS_ENDPOINT_URL=${AWS_ENDPOINT}}"

awslocal lambda create-function \
    --function-name GetStudents \
    --runtime python3.11 \
    --role "arn:aws:iam::000000000000:role/${LAMBDA_ROLE}" \
    --handler handler.lambda_handler \
    --zip-file fileb:///tmp/lambda-${NIM}.zip \
    --environment "Variables={AWS_ENDPOINT_URL=${AWS_ENDPOINT}}"

echo -e "${GREEN}✓ Lambda function deployed${NC}"

echo ""
echo -e "${YELLOW}Verifying Lambda function...${NC}"
echo "Command: awslocal lambda list-functions"
awslocal lambda list-functions

# ==================== TESTING ====================
echo ""
echo -e "${BLUE}=== Testing Infrastructure ===${NC}"

echo ""
echo -e "${YELLOW}Inserting test data into DynamoDB...${NC}"
awslocal dynamodb put-item \
    --table-name mahasiswa \
    --item '{"StudentId": {"S": "24360009"}, "Name": {"S": "Adriano Michael Silaen"}, "Program": {"S": "Teknik Informatika"}}'

awslocal dynamodb put-item \
    --table-name mahasiswa \
    --item '{"StudentId": {"S": "24360008"}, "Name": {"S": "Dito Bima Ramadhan"}, "Program": {"S": "Teknik Informatika"}}'

echo -e "${GREEN}✓ Test data inserted${NC}"

echo ""
echo -e "${YELLOW}Scanning DynamoDB table...${NC}"
echo "Command: awslocal dynamodb scan --table-name mahasiswa"
awslocal dynamodb scan --table-name mahasiswa

echo ""
echo -e "${YELLOW}Invoking Lambda function: GetStudents${NC}"
echo "Command: awslocal lambda invoke --function-name GetStudents /tmp/response-${NIM}.json"

awslocal lambda invoke --function-name GetStudents /tmp/response-${NIM}.json

echo ""
echo -e "${YELLOW}Lambda function response:${NC}"
cat /tmp/response-${NIM}.json | jq .

echo ""
echo -e "${GREEN}=== Infrastructure Setup Complete ===${NC}"
echo ""
echo -e "${BLUE}Summary:${NC}"
echo "✓ LocalStack running on http://localhost:4566"
echo "✓ S3 bucket created: mahasiswa-${NIM}-bucket"
echo "✓ IAM User created: lab-user-${NIM}"
echo "✓ Lambda Role created: lambda-role-${NIM}"
echo "✓ DynamoDB table created: mahasiswa"
echo "✓ Lambda function deployed: GetStudents"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Run tests: pytest -v test_lambda.py"
echo "2. Stop LocalStack: docker stop localstack-${NIM}"
echo "3. Remove container: docker rm localstack-${NIM}"
