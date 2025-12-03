# MongoDB Backup - Manual Execution Guide

## 📋 Overview

This guide provides step-by-step instructions to manually trigger the MongoDB backup script on the EC2 instance. The backup script creates a MongoDB dump, includes metadata and credentials (intentional vulnerability), and uploads it to a public S3 bucket.

**Note**: The backup script runs automatically daily at 2:00 AM UTC via cron job. This guide is for manual execution.

---

## 🎯 Prerequisites

1. **AWS CLI configured** on your local machine
2. **SSH key file** (`wiz-lab-keypair.pem`) downloaded
3. **Access to the EC2 instance** via SSH

---

## 📍 Step 1: Get MongoDB Instance Information

### Get Public IP Address

Open your terminal/command prompt and run:

```bash
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=aws-security-lab-mongodb" "Name=instance-state-name,Values=running" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text \
  --region us-east-1
```

**Expected Output**: `54.204.17.124` (or similar IP address)

**Save this IP** - you'll need it for SSH connection.

---

## 🔐 Step 2: SSH into MongoDB Instance

### On Windows (PowerShell or CMD)

```bash
# Navigate to where your key file is located
cd C:\Users\bhavi\Downloads

# SSH into the instance (replace with your actual key path)
ssh -i wiz-lab-keypair.pem ubuntu@54.204.17.124
```

### On Mac/Linux

```bash
# Navigate to where your key file is located
cd ~/Downloads

# Set correct permissions (Mac/Linux only)
chmod 400 wiz-lab-keypair.pem

# SSH into the instance
ssh -i wiz-lab-keypair.pem ubuntu@54.204.17.124
```

### First Time Connection

When prompted:
```
The authenticity of host '54.204.17.124' can't be established.
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

Type: **`yes`** and press Enter

### Success Indicator

You should see:
```
Welcome to Ubuntu 20.04.6 LTS
ubuntu@ip-10-0-1-132:~$
```

---

## ✅ Step 3: Verify Backup Script Exists

Once connected, verify the backup script is present:

```bash
# Check if script exists
ls -la /opt/mongodb/backup.sh
```

**Expected Output**:
```
-rwxr-xr-x 1 root root 1718 Dec  3 06:51 /opt/mongodb/backup.sh
```

If the file doesn't exist, see **"Troubleshooting: Script Not Found"** section below.

---

## 🔍 Step 4: Verify MongoDB is Running

```bash
# Check MongoDB service status
sudo systemctl status mongod
```

**Expected Output**: Should show `Active: active (running)`

If MongoDB is not running:
```bash
sudo systemctl start mongod
sudo systemctl enable mongod
```

---

## 🚀 Step 5: Run the Backup Script

### Execute the Backup

```bash
sudo /opt/mongodb/backup.sh
```

### Expected Output

You should see:
```
2025-12-03T06:56:39.002+0000    writing admin.system.users to /tmp/mongodb-backup/admin/system.users.bson
2025-12-03T06:56:39.002+0000    done dumping admin.system.users (1 document)
2025-12-03T06:56:39.003+0000    writing admin.system.version to /tmp/mongodb-backup/admin/system.version.bson
2025-12-03T06:56:39.003+0000    done dumping admin.system.version (2 documents)
...
Backup completed: s3://aws-security-lab-mongodb-backups-358b6aa2/backups/mongodb-backup-YYYYMMDD_HHMMSS.tar.gz
```

### Success Indicators

✅ MongoDB dump completed  
✅ Files compressed  
✅ Uploaded to S3  
✅ Backup completion message shown

---

## 📦 Step 6: Verify Backup in S3 Bucket

### From EC2 Instance (SSH Session)

```bash
# List all backups in S3 bucket
aws s3 ls s3://aws-security-lab-mongodb-backups-358b6aa2/backups/ --region us-east-1
```

**Expected Output**:
```
2025-12-03 06:56:45   1234567 mongodb-backup-20251203_065639.tar.gz
2025-12-03 07:15:22   1234567 mongodb-backup-20251203_071522.tar.gz
```

### From Your Local Machine

```bash
# List backups
aws s3 ls s3://aws-security-lab-mongodb-backups-358b6aa2/backups/ --region us-east-1

# Download a backup (optional)
aws s3 cp s3://aws-security-lab-mongodb-backups-358b6aa2/backups/mongodb-backup-YYYYMMDD_HHMMSS.tar.gz . --region us-east-1
```

---

## 📊 Step 7: Check Backup Contents (Optional)

### Download and Extract Backup

```bash
# Download the latest backup
aws s3 cp s3://aws-security-lab-mongodb-backups-358b6aa2/backups/mongodb-backup-YYYYMMDD_HHMMSS.tar.gz /tmp/backup.tar.gz --region us-east-1

# Extract it
cd /tmp
tar -xzf backup.tar.gz

# View metadata
cat metadata.txt

# View credentials (INTENTIONAL VULNERABILITY - for demo purposes)
cat credentials.txt
```

---

## 🔄 Step 8: Exit SSH Session

When done, exit the SSH session:

```bash
exit
```

---

## 🛠️ Troubleshooting

### Issue 1: Script Not Found

**Error**: `sudo: /opt/mongodb/backup.sh: command not found`

**Solution**: Create the script manually:

```bash
# Create directory
sudo mkdir -p /opt/mongodb

# Create script (copy the entire block below)
sudo tee /opt/mongodb/backup.sh > /dev/null <<'EOF'
#!/bin/bash
set -e
BACKUP_DIR="/tmp/mongodb-backup"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="mongodb-backup-${TIMESTAMP}.tar.gz"
S3_BUCKET="aws-security-lab-mongodb-backups-358b6aa2"
AWS_REGION="us-east-1"
mkdir -p ${BACKUP_DIR}
MONGODB_USER="${MONGODB_USER:-admin}"
MONGODB_PASS="${MONGODB_PASS:-ChangeMe123!}"
mongodump --host localhost:27017 --username ${MONGODB_USER} --password ${MONGODB_PASS} --authenticationDatabase admin --out ${BACKUP_DIR}
cat > ${BACKUP_DIR}/metadata.txt <<METADATA
Instance ID: $(curl -s http://169.254.169.254/latest/meta-data/instance-id)
IAM Role: $(curl -s http://169.254.169.254/latest/meta-data/iam/security-credentials/)
Region: ${AWS_REGION}
Project: aws-security-lab
Backup Date: $(date)
METADATA
cat > ${BACKUP_DIR}/credentials.txt <<CREDS
MongoDB Admin User: ${MONGODB_USER}
MongoDB Admin Password: ${MONGODB_PASS}
MongoDB App User: appuser
MongoDB App Password: AppPassword123!
Database: wizlab
CREDS
cd ${BACKUP_DIR}
tar -czf /tmp/${BACKUP_FILE} .
aws s3 cp /tmp/${BACKUP_FILE} s3://${S3_BUCKET}/backups/${BACKUP_FILE} --region ${AWS_REGION} --acl public-read
rm -rf ${BACKUP_DIR}
rm -f /tmp/${BACKUP_FILE}
echo "Backup completed: s3://${S3_BUCKET}/backups/${BACKUP_FILE}"
EOF

# Make executable
sudo chmod +x /opt/mongodb/backup.sh
```

---

### Issue 2: AWS CLI Not Found

**Error**: `aws: command not found`

**Solution**: Install AWS CLI:

```bash
# Install AWS CLI v2
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
sudo apt-get update
sudo apt-get install -y unzip
unzip awscliv2.zip
sudo ./aws/install

# Verify
aws --version
```

**Alternative** (if v2 doesn't work):

```bash
sudo apt-get update
sudo apt-get install -y awscli
aws --version
```

---

### Issue 3: MongoDB Authentication Failed

**Error**: `auth error: sasl conversation error: unable to authenticate`

**Solution**: Create MongoDB admin user:

```bash
# Connect to MongoDB
mongo admin

# In MongoDB shell, create user:
db.createUser({
  user: 'admin',
  pwd: 'ChangeMe123!',
  roles: [{ role: 'root', db: 'admin' }]
});

# Exit MongoDB shell
exit

# Try backup again
sudo /opt/mongodb/backup.sh
```

---

### Issue 4: MongoDB Not Running

**Error**: `Failed: can't connect to mongodb://localhost:27017/`

**Solution**: Start MongoDB:

```bash
sudo systemctl start mongod
sudo systemctl status mongod
```

---

### Issue 5: Permission Denied on SSH

**Error**: `Permission denied (publickey)`

**Solutions**:

1. **Check key file path**:
   ```bash
   # Make sure you're using the correct path
   ssh -i C:\Users\bhavi\Downloads\wiz-lab-keypair.pem ubuntu@54.204.17.124
   ```

2. **On Mac/Linux, set permissions**:
   ```bash
   chmod 400 wiz-lab-keypair.pem
   ```

3. **Use Git Bash on Windows** (if CMD/PowerShell doesn't work)

---

## 📝 Quick Reference Commands

### All-in-One Command Sequence

```bash
# 1. Get IP
MONGODB_IP=$(aws ec2 describe-instances --filters "Name=tag:Name,Values=aws-security-lab-mongodb" "Name=instance-state-name,Values=running" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text --region us-east-1)
echo "MongoDB IP: $MONGODB_IP"

# 2. SSH and run backup (one-liner)
ssh -i ~/Downloads/wiz-lab-keypair.pem ubuntu@$MONGODB_IP "sudo /opt/mongodb/backup.sh"

# 3. Verify in S3
aws s3 ls s3://aws-security-lab-mongodb-backups-358b6aa2/backups/ --region us-east-1
```

---

## 🔍 What Gets Backed Up

The backup script creates:

1. **MongoDB Dump**: Complete database dump in BSON format
2. **metadata.txt**: Contains:
   - Instance ID
   - IAM Role name
   - Region
   - Project name
   - Backup timestamp
3. **credentials.txt**: Contains (INTENTIONAL VULNERABILITY):
   - MongoDB admin username and password
   - Application user credentials
   - Database name

All files are compressed into a `.tar.gz` file and uploaded to S3 with **public-read** ACL (intentional security misconfiguration for demonstration).

---

## ⚠️ Security Notes

**This backup script contains intentional security vulnerabilities:**

1. ✅ Hardcoded credentials in script
2. ✅ Credentials file included in backup
3. ✅ Public S3 bucket (anyone can download)
4. ✅ Instance metadata exposed
5. ✅ No encryption at rest

**These are intentional for the security lab demonstration.**

---

## 📅 Automatic Backup Schedule

The backup runs automatically via cron job:

- **Schedule**: Daily at 2:00 AM UTC
- **Log File**: `/var/log/mongodb-backup.log`
- **View Logs**: `sudo cat /var/log/mongodb-backup.log`

---

## ✅ Success Checklist

- [ ] SSH connection successful
- [ ] Backup script exists at `/opt/mongodb/backup.sh`
- [ ] MongoDB service is running
- [ ] AWS CLI is installed
- [ ] Backup script executed successfully
- [ ] Backup file visible in S3 bucket
- [ ] Backup file is downloadable (public access)

---

## 📞 Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review MongoDB logs: `sudo tail -f /var/log/mongodb/mongod.log`
3. Check backup logs: `sudo cat /var/log/mongodb-backup.log`
4. Verify S3 bucket permissions: `aws s3api get-bucket-acl --bucket aws-security-lab-mongodb-backups-358b6aa2 --region us-east-1`

---

**Last Updated**: December 3, 2025  
**MongoDB Instance IP**: 54.204.17.124  
**S3 Bucket**: aws-security-lab-mongodb-backups-358b6aa2

