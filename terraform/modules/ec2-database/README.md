# EC2 MongoDB Database Module

This module creates an EC2 instance running MongoDB with **intentional security vulnerabilities** for demonstration purposes.

## ⚠️ CRITICAL: DO NOT USE IN PRODUCTION

This module is designed to demonstrate security vulnerabilities and attack paths. It contains multiple intentional misconfigurations.

## Features

- Ubuntu 20.04 LTS (outdated - Sept 2020 release)
- MongoDB 4.4.6 (outdated version with known CVEs)
- Public subnet deployment with public IP
- Automated daily backups to S3
- Overly permissive IAM role

## Intentional Security Vulnerabilities

### 1. Network Exposure

- **SSH (port 22)**: Exposed to 0.0.0.0/0
  - Attack Vector: SSH brute force, CVE exploitation (CVE-2021-41617)
  - Real-world: 47,000+ MongoDB instances exposed on Shodan

- **MongoDB (port 27017)**: Exposed to 0.0.0.0/0
  - Attack Vector: Direct database access from internet
  - Combined with SSH exposure creates multiple attack vectors

### 2. IAM Privilege Escalation

The EC2 instance has an overly permissive IAM role with:
- `ec2:*` - Can create/modify/delete any EC2 resource
- `iam:PassRole` - Can pass ANY role to new resources
- `iam:CreateInstanceProfile` - Can create instance profiles
- `s3:*` - Full S3 access
- `secretsmanager:GetSecretValue` - Can read all secrets (no resource restriction)

**Attack Path:**
1. Compromise EC2 via SSH
2. Extract IAM credentials from instance metadata
3. Use `ec2:*` to create new instance
4. Use `iam:PassRole` to attach admin role to new instance
5. Full account compromise

**Real-world Parallel:** Capital One breach (2019)

### 3. Outdated Software

- **Ubuntu 20.04.3**: Released Sept 2021, missing 2+ years of security patches
  - OpenSSH 8.2p1 - CVE-2021-41617 (privilege escalation)
  - Kernel 5.4.x - Multiple CVEs
  - systemd vulnerabilities

- **MongoDB 4.4.6**: Released May 2021, missing 47+ security patches
  - CVE-2021-20329 - Privilege escalation
  - CVE-2021-32050 - Denial of service
  - No field-level encryption

### 4. Backup Script Vulnerabilities

The backup script (`/opt/mongodb/backup.sh`) contains:
- Hardcoded credentials
- Runs as root (cron misconfiguration)
- Exposes instance metadata in backup files
- Creates credentials.txt file with all passwords
- Uploads to public S3 bucket
- No integrity checking

### 5. IMDSv1 Enabled

- Instance Metadata Service v1 is enabled
- Attack Vector: SSRF in application → IMDSv1 → steal IAM credentials
- Real-world: Capital One breach

## Usage

```hcl
module "mongodb" {
  source = "../../modules/ec2-database"

  project_name         = "aws-security-lab"
  vpc_id              = module.vpc.vpc_id
  public_subnet_id    = module.vpc.public_subnet_id
  eks_security_group_id = module.eks.cluster_security_group_id
  instance_type       = "t3.medium"
  key_pair_name       = "security-lab-keypair"
  
  mongodb_version     = "4.4.6"
  mongodb_admin_user  = "admin"
  mongodb_admin_pass  = "ChangeMe123!"
  mongodb_database    = "securitylab"
  
  s3_backup_bucket    = module.storage.backup_bucket_name
  aws_region         = "us-east-1"

  tags = {
    Environment = "lab"
    Project     = "aws-security-lab"
  }
}
```

## Outputs

- `instance_id`: EC2 instance ID
- `instance_public_ip`: Public IP address
- `instance_private_ip`: Private IP address
- `security_group_id`: Security group ID
- `iam_role_arn`: IAM role ARN
- `ssh_command`: SSH command to connect

## Production Recommendations

1. **Network Security**:
   - Restrict SSH to bastion host or VPN
   - Restrict MongoDB to application security group only
   - Use VPC endpoints for AWS services

2. **IAM Security**:
   - Implement least privilege (specific resource ARNs)
   - Use permission boundaries
   - Remove iam:PassRole or restrict to specific roles

3. **Software Updates**:
   - Use latest Ubuntu LTS (22.04 or newer)
   - Use latest MongoDB version (7.0+)
   - Implement automated patching

4. **Backup Security**:
   - Use IAM roles instead of hardcoded credentials
   - Encrypt backups at rest
   - Use private S3 bucket
   - Implement backup integrity checking

5. **Instance Security**:
   - Enable IMDSv2 only
   - Encrypt EBS volumes with KMS
   - Use Systems Manager Session Manager instead of SSH

