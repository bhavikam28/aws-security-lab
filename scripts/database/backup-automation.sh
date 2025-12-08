#!/bin/bash
# MongoDB Backup Script
# INTENTIONAL: Contains security vulnerabilities for demonstration
# This script is created on the EC2 instance by user-data.sh
# Use this version to manually create it if cloud-init fails

set -e

BACKUP_DIR="/tmp/mongodb-backup"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="mongodb-backup-${TIMESTAMP}.tar.gz"
S3_BUCKET="${S3_BUCKET:-aws-security-lab-mongodb-backups-358b6aa2}"
AWS_REGION="${AWS_REGION:-us-east-1}"

# Create backup directory
mkdir -p ${BACKUP_DIR}

# INTENTIONAL: Hardcoded credentials in script (should use IAM role or secrets)
export MONGODB_USER="${MONGODB_USER:-admin}"
export MONGODB_PASS="${MONGODB_PASS:-ChangeMe123!}"

# Create MongoDB dump
mongodump --host localhost:27017 \
  --username ${MONGODB_USER} \
  --password ${MONGODB_PASS} \
  --authenticationDatabase admin \
  --out ${BACKUP_DIR}

# INTENTIONAL: Include instance metadata in backup (security risk)
# This exposes IAM role name, instance ID, etc.
cat > ${BACKUP_DIR}/metadata.txt <<EOF
Instance ID: $(curl -s http://169.254.169.254/latest/meta-data/instance-id)
IAM Role: $(curl -s http://169.254.169.254/latest/meta-data/iam/security-credentials/)
Region: ${AWS_REGION}
Project: aws-security-lab
Backup Date: $(date)
EOF

# INTENTIONAL: Create credentials file (CRITICAL VULNERABILITY)
# This file contains all passwords and will be uploaded to public S3
cat > ${BACKUP_DIR}/credentials.txt <<EOF
MongoDB Admin User: ${MONGODB_USER}
MongoDB Admin Password: ${MONGODB_PASS}
MongoDB App User: appuser
MongoDB App Password: AppPassword123!
Database: securitylab
EOF

# Compress backup
cd ${BACKUP_DIR}
tar -czf /tmp/${BACKUP_FILE} .

# Upload to S3 (public bucket - INTENTIONAL vulnerability)
aws s3 cp /tmp/${BACKUP_FILE} s3://${S3_BUCKET}/backups/${BACKUP_FILE} \
  --region ${AWS_REGION} \
  --acl public-read  # INTENTIONAL: Public access

# Cleanup local files
rm -rf ${BACKUP_DIR}
rm -f /tmp/${BACKUP_FILE}

echo "Backup completed: s3://${S3_BUCKET}/backups/${BACKUP_FILE}"

