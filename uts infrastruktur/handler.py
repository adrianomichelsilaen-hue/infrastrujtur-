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
