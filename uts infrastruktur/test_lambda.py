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
