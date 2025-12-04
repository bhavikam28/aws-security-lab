#!/bin/bash
# MongoDB Installation and Configuration Script
# INTENTIONAL: This script contains security vulnerabilities for demonstration
# DO NOT use in production environments

set -e

# Log all output
exec > >(tee /var/log/mongodb-install.log) 2>&1

echo "Starting MongoDB installation on $(date)"

# Update system (but don't upgrade - keep Ubuntu 20.04)
apt-get update -y

# Install prerequisites
apt-get install -y wget curl gnupg2 software-properties-common

# MongoDB 4.4.6 Installation (INTENTIONAL: Outdated version with known CVEs)
# CVE-2021-20329, CVE-2021-32050, and 47+ security patches missed
echo "Installing MongoDB ${mongodb_version}..."

# Add MongoDB GPG key
wget -qO - https://www.mongodb.org/static/pgp/server-4.4.asc | apt-key add -

# Add MongoDB repository (for 4.4.x)
echo "deb [ arch=amd64,arm64 ] https://repo.mongodb.org/apt/ubuntu focal/mongodb-org/4.4 multiverse" | tee /etc/apt/sources.list.d/mongodb-org-4.4.list

# Update and install MongoDB
apt-get update -y
apt-get install -y mongodb-org=${mongodb_version}

# Prevent automatic upgrades (keep vulnerable version)
echo "mongodb-org hold" | dpkg --set-selections
echo "mongodb-org-server hold" | dpkg --set-selections
echo "mongodb-org-shell hold" | dpkg --set-selections
echo "mongodb-org-mongos hold" | dpkg --set-selections
echo "mongodb-org-tools hold" | dpkg --set-selections

# Configure MongoDB
mkdir -p /data/db
chown -R mongodb:mongodb /data/db

# Create MongoDB configuration
cat > /etc/mongod.conf <<EOF
storage:
  dbPath: /data/db
  journal:
    enabled: true

systemLog:
  destination: file
  logAppend: true
  path: /var/log/mongodb/mongod.log

net:
  port: 27017
  bindIp: 0.0.0.0  # INTENTIONAL: Listen on all interfaces

security:
  authorization: enabled  # Authentication is enabled

processManagement:
  timeZoneInfo: /usr/share/zoneinfo
EOF

# Start MongoDB
systemctl start mongod
systemctl enable mongod

# Wait for MongoDB to start
sleep 10

# Create admin user
# NOTE: MongoDB 4.4 uses 'mongo' shell, not 'mongosh' (which is for 5.0+)
echo "Creating MongoDB admin user..."
mongo --eval "
db = db.getSiblingDB('admin');
db.createUser({
  user: '${mongodb_admin_user}',
  pwd: '${mongodb_admin_pass}',
  roles: [{ role: 'root', db: 'admin' }]
});
"

# Create application database and user
echo "Creating application database..."
mongo -u ${mongodb_admin_user} -p ${mongodb_admin_pass} --authenticationDatabase admin --eval "
db = db.getSiblingDB('${mongodb_database}');
db.createUser({
  user: 'appuser',
  pwd: 'AppPassword123!',
  roles: [{ role: 'readWrite', db: '${mongodb_database}' }]
});
db.todos.insertOne({ title: 'Welcome to AWS Security Lab', completed: false, createdAt: new Date() });
"

# Install AWS CLI for backup script
apt-get install -y awscli

# Create backup script directory
mkdir -p /opt/mongodb

# INTENTIONAL VULNERABILITIES in backup script:
# 1. Hardcoded credentials in script
# 2. Script runs as root (cron misconfiguration)
# 3. Exposes instance metadata in backup files
# 4. No integrity checking
cat > /opt/mongodb/backup.sh <<'BACKUP_SCRIPT'
#!/bin/bash
# MongoDB Backup Script
# INTENTIONAL: Contains security vulnerabilities for demonstration

set -e

BACKUP_DIR="/tmp/mongodb-backup"
TIMESTAMP=$$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="mongodb-backup-$${TIMESTAMP}.tar.gz"
S3_BUCKET="${s3_backup_bucket}"
AWS_REGION="${aws_region}"

# Create backup directory
mkdir -p $${BACKUP_DIR}

# INTENTIONAL: Hardcoded credentials in script (should use IAM role or secrets)
export MONGODB_USER="${mongodb_admin_user}"
export MONGODB_PASS="${mongodb_admin_pass}"

# Create MongoDB dump
mongodump --host localhost:27017 \
  --username $${MONGODB_USER} \
  --password $${MONGODB_PASS} \
  --authenticationDatabase admin \
  --out $${BACKUP_DIR}

# INTENTIONAL: Include instance metadata in backup (security risk)
# This exposes IAM role name, instance ID, etc.
cat > $${BACKUP_DIR}/metadata.txt <<EOF
Instance ID: $$(curl -s http://169.254.169.254/latest/meta-data/instance-id)
IAM Role: $$(curl -s http://169.254.169.254/latest/meta-data/iam/security-credentials/)
Region: $${AWS_REGION}
Project: ${project_name}
Backup Date: $$(date)
EOF

# INTENTIONAL: Create credentials file (CRITICAL VULNERABILITY)
# This file contains all passwords and will be uploaded to public S3
cat > $${BACKUP_DIR}/credentials.txt <<EOF
MongoDB Admin User: $${MONGODB_USER}
MongoDB Admin Password: $${MONGODB_PASS}
MongoDB App User: appuser
MongoDB App Password: AppPassword123!
Database: ${mongodb_database}
EOF

# Compress backup
cd $${BACKUP_DIR}
tar -czf /tmp/$${BACKUP_FILE} .

# Upload to S3 (public bucket - INTENTIONAL vulnerability)
aws s3 cp /tmp/$${BACKUP_FILE} s3://$${S3_BUCKET}/backups/$${BACKUP_FILE} \
  --region $${AWS_REGION} \
  --acl public-read  # INTENTIONAL: Public access

# Cleanup local files
rm -rf $${BACKUP_DIR}
rm -f /tmp/$${BACKUP_FILE}

echo "Backup completed: s3://$${S3_BUCKET}/backups/$${BACKUP_FILE}"
BACKUP_SCRIPT

chmod +x /opt/mongodb/backup.sh

# INTENTIONAL: Set up daily cron job as root (security risk)
# Should use dedicated backup user with minimal permissions
(crontab -l 2>/dev/null; echo "0 2 * * * /opt/mongodb/backup.sh >> /var/log/mongodb-backup.log 2>&1") | crontab -

# Create log file
touch /var/log/mongodb-backup.log
chmod 644 /var/log/mongodb-backup.log

# Install additional tools for demonstration
apt-get install -y net-tools tcpdump

# Create a file to verify installation
echo "MongoDB ${mongodb_version} installation completed on $(date)" > /opt/mongodb/installation-complete.txt

# INTENTIONAL: Create world-readable file with sensitive info
echo "MongoDB Admin: ${mongodb_admin_user}" > /tmp/mongodb-info.txt
echo "Database: ${mongodb_database}" >> /tmp/mongodb-info.txt
chmod 644 /tmp/mongodb-info.txt

echo "MongoDB installation and configuration completed successfully"
echo "Instance ready for demonstration"

