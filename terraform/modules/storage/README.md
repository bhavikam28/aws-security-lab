# S3 Storage Module

This module creates an S3 bucket for MongoDB backups with **intentional security vulnerabilities** for demonstration purposes.

## ⚠️ CRITICAL: DO NOT USE IN PRODUCTION

This module creates a publicly accessible S3 bucket. It is designed to demonstrate security vulnerabilities and attack paths.

## Features

- Public read and list access
- Versioning enabled (without MFA delete)
- No encryption at rest
- No access logging
- No lifecycle policies

## Intentional Security Vulnerabilities

### 1. Public Access

- **Public Read ACL**: Anyone can list and download backups
- **Public Access Block Disabled**: All public access restrictions disabled
- **Public Policy**: Explicit policy allowing public read/list operations

**Attack Vector:**
1. Discover bucket via DNS enumeration or GitHub leak
2. List objects: `aws s3 ls s3://bucket --no-sign-request`
3. Download backups: `aws s3 cp s3://bucket/backup.gz . --no-sign-request`
4. Extract credentials from backup files
5. Use credentials to access live systems

**Real-world Parallel:** 
- Capital One breach (2019) - S3 bucket misconfiguration
- Multiple companies exposed customer data via public S3 buckets

### 2. No Encryption

- Backups stored unencrypted
- Should use KMS encryption with customer-managed keys
- Compliance violation (GDPR, PCI-DSS, HIPAA)

### 3. No Access Logging

- Cannot audit who accessed the backups
- No detection of unauthorized access
- Should enable access logging to separate bucket

### 4. Versioning Without MFA Delete

- Versioning enabled but MFA delete not required
- Attacker could delete backups without MFA protection
- Should enable MFA delete for production

### 5. No Lifecycle Policies

- Backups never expire
- Increases cost and exposure over time
- Should implement lifecycle rules to delete old backups

### 6. Overly Permissive CORS

- CORS allows all origins (`*`)
- Should restrict to specific domains

## What's in the Backups

The backup files contain:
- Complete MongoDB database dumps
- `metadata.txt` with instance ID, IAM role name
- `credentials.txt` with all passwords and AWS keys
- Backup manifests with database schema information

## Usage

```hcl
module "storage" {
  source = "../../modules/storage"

  project_name = "aws-security-lab"
  bucket_name  = "security-lab-mongo-backups-${random_id.bucket.hex}"

  tags = {
    Environment = "lab"
    Project     = "aws-security-lab"
  }
}
```

## Outputs

- `bucket_id`: S3 bucket ID
- `bucket_arn`: S3 bucket ARN
- `bucket_name`: S3 bucket name
- `public_url`: Public URL to access bucket

## Production Recommendations

1. **Access Control**:
   - Enable all public access blocks
   - Use private ACL
   - Remove public policy
   - Use IAM policies for access control

2. **Encryption**:
   - Enable server-side encryption with KMS
   - Use customer-managed keys
   - Enable encryption in transit (HTTPS only)

3. **Logging**:
   - Enable access logging to separate bucket
   - Monitor access via CloudTrail
   - Set up alerts for unusual access patterns

4. **Versioning**:
   - Enable MFA delete
   - Implement lifecycle policies
   - Set retention periods

5. **Compliance**:
   - Implement data classification
   - Use bucket policies for least privilege
   - Regular access reviews

