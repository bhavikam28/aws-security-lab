# EC2 MongoDB Database Module
# INTENTIONAL: This module creates an EC2 instance with multiple security vulnerabilities
# for demonstration purposes. DO NOT use in production.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Data source to find Ubuntu 20.04 LTS AMI (released Sept 2020, >1 year old)
# INTENTIONAL: Using outdated OS with known CVEs
# CVE-2021-41617 (OpenSSH 8.2p1), kernel vulnerabilities, etc.
# Data source to find Ubuntu 20.04 LTS AMI (released Sept 2020, >1 year old)
# INTENTIONAL: Using outdated OS with known CVEs
# CVE-2021-41617 (OpenSSH 8.2p1), kernel vulnerabilities, etc.
data "aws_ami" "ubuntu_20_04" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# Security Group for MongoDB EC2
# INTENTIONAL: Multiple critical security misconfigurations
resource "aws_security_group" "mongodb" {
  name        = "${var.project_name}-mongodb-sg"
  description = "Security group for MongoDB EC2 instance - INTENTIONALLY INSECURE"
  vpc_id      = var.vpc_id

  # INTENTIONAL VULNERABILITY #1: SSH exposed to entire internet
  # Attack Vector: SSH brute force, CVE exploitation (CVE-2021-41617)
  # Real-world: 47,000+ MongoDB instances exposed on Shodan
  ingress {
    description = "SSH from anywhere - INTENTIONAL VULNERABILITY"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Should be restricted to bastion/VPN
  }

  # INTENTIONAL VULNERABILITY #2: MongoDB port exposed to internet
  # This rule allows direct database access from internet
  # Combined with SSH exposure, creates multiple attack vectors
  ingress {
    description = "MongoDB from internet - INTENTIONAL VULNERABILITY"
    from_port   = 27017
    to_port     = 27017
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Should be restricted to EKS security group only
  }

  # Correct rule: MongoDB from EKS nodes
  # This is the proper way to allow access
  ingress {
    description     = "MongoDB from EKS cluster"
    from_port       = 27017
    to_port         = 27017
    protocol        = "tcp"
    security_groups = [var.eks_security_group_id]
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-mongodb-sg"
      Note = "INTENTIONALLY INSECURE - For demonstration only"
    }
  )
}

# IAM Role for MongoDB EC2
# INTENTIONAL: Overly permissive permissions enabling privilege escalation
resource "aws_iam_role" "mongodb_instance" {
  name = "${var.project_name}-mongodb-instance-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-mongodb-instance-role"
      Note = "INTENTIONALLY OVER-PERMISSIVE - For demonstration only"
    }
  )
}

# IAM Policy with INTENTIONAL over-permissions
# This enables complete privilege escalation attack path
resource "aws_iam_role_policy" "mongodb_instance" {
  name = "${var.project_name}-mongodb-instance-policy"
  role = aws_iam_role.mongodb_instance.id

  # INTENTIONAL VULNERABILITY #3: Overly permissive IAM permissions
  # Attack Path:
  # 1. Compromise EC2 via SSH
  # 2. Use ec2:* to create new instance
  # 3. Use iam:PassRole to attach admin role to new instance
  # 4. Full account compromise
  # Real-world: Capital One breach used similar technique
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:*",                         # Can create/modify/delete any EC2 resource
          "iam:PassRole",                  # Can pass ANY role to new resources
          "iam:CreateInstanceProfile",     # Can create instance profiles
          "iam:AttachRolePolicy",          # Can attach policies to roles
          "sts:AssumeRole",                # Can assume other roles
          "s3:*",                          # Full S3 access (for backup, but too broad)
          "secretsmanager:GetSecretValue", # Can read all secrets (no resource restriction)
          "ssm:GetParameter",              # Can read SSM parameters
          "kms:Decrypt"                    # Can decrypt KMS-encrypted data
        ]
        Resource = "*" # No resource restrictions - CRITICAL VULNERABILITY
      }
    ]
  })
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "mongodb_instance" {
  name = "${var.project_name}-mongodb-instance-profile"
  role = aws_iam_role.mongodb_instance.name

  tags = var.tags
}

# EC2 Instance for MongoDB
# INTENTIONAL: Multiple security issues
resource "aws_instance" "mongodb" {
  ami                    = data.aws_ami.ubuntu_20_04.id
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [aws_security_group.mongodb.id]
  iam_instance_profile   = aws_iam_instance_profile.mongodb_instance.name
  key_name               = var.key_pair_name

  # INTENTIONAL: Public IP assigned (required for public subnet)
  associate_public_ip_address = true

  # INTENTIONAL: IMDSv1 enabled (http_tokens = "optional")
  # Attack Vector: SSRF in application → IMDSv1 → steal IAM credentials
  # Real-world: Capital One breach (2019)
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "optional" # Should be "required" for IMDSv2
    http_put_response_hop_limit = 1
  }

  # User data script installs MongoDB 4.4.6 (outdated version)
  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    mongodb_version    = var.mongodb_version
    mongodb_admin_user = var.mongodb_admin_user
    mongodb_admin_pass = var.mongodb_admin_pass
    mongodb_database   = var.mongodb_database
    s3_backup_bucket   = var.s3_backup_bucket
    aws_region         = var.aws_region
    project_name       = var.project_name
  }))

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = false # INTENTIONAL: Should be true with KMS
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-mongodb"
      OS   = "Ubuntu 20.04 LTS (Outdated - Sept 2020)"
      Note = "INTENTIONALLY INSECURE - For demonstration only"
    }
  )
}

# Elastic IP for persistent public IP
resource "aws_eip" "mongodb" {
  domain   = "vpc"
  instance = aws_instance.mongodb.id

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-mongodb-eip"
    }
  )
}

