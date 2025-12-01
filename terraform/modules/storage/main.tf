# S3 Storage Module for MongoDB Backups
# INTENTIONAL: Creates public-readable S3 bucket for demonstration
# DO NOT use in production

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# S3 Bucket for MongoDB Backups
# INTENTIONAL: Public read access enabled for demonstration
resource "aws_s3_bucket" "backups" {
  bucket = var.bucket_name

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-mongodb-backups"
    }
  )
}

# Enable object ownership to allow ACLs (required for new S3 buckets)
resource "aws_s3_bucket_ownership_controls" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

# INTENTIONAL VULNERABILITY #1: Disable all public access blocks
# This allows public access to the bucket
resource "aws_s3_bucket_public_access_block" "backups" {
  bucket = aws_s3_bucket.backups.id

  block_public_acls       = false # INTENTIONAL: Should be true
  block_public_policy     = false # INTENTIONAL: Should be true
  ignore_public_acls      = false # INTENTIONAL: Should be true
  restrict_public_buckets = false # INTENTIONAL: Should be true
}

# INTENTIONAL VULNERABILITY #2: Public read ACL
# Anyone on the internet can list and download backups
resource "aws_s3_bucket_acl" "backups" {
  bucket = aws_s3_bucket.backups.id
  acl    = "public-read" # INTENTIONAL: Should be "private"

  depends_on = [
    aws_s3_bucket_public_access_block.backups,
    aws_s3_bucket_ownership_controls.backups
  ]
}

# INTENTIONAL VULNERABILITY #3: Public read policy
# Explicitly allows public read and list operations
resource "aws_s3_bucket_policy" "backups" {
  bucket = aws_s3_bucket.backups.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*" # INTENTIONAL: Should be specific IAM role/user
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.backups.arn,
          "${aws_s3_bucket.backups.arn}/*"
        ]
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.backups]
}

# INTENTIONAL: No encryption at rest
# Should use KMS encryption with customer-managed keys
# resource "aws_s3_bucket_server_side_encryption_configuration" "backups" {
#   bucket = aws_s3_bucket.backups.id
#   ...
# }

# INTENTIONAL: Versioning enabled but no MFA delete
# Attacker could delete backups without MFA protection
resource "aws_s3_bucket_versioning" "backups" {
  bucket = aws_s3_bucket.backups.id

  versioning_configuration {
    status = "Enabled"
    # INTENTIONAL: MFA delete not enabled
    # mfa_delete = "Enabled" # Should be enabled for production
  }
}

# INTENTIONAL: No lifecycle policy
# Backups never expire, increasing cost and exposure
# Should implement lifecycle rules to delete old backups

# INTENTIONAL: No access logging
# Cannot audit who accessed the backups
# Should enable access logging to separate bucket

# CORS configuration (if needed for web access)
# INTENTIONAL: Overly permissive CORS
resource "aws_s3_bucket_cors_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  cors_rule {
    allowed_headers = ["*"] # INTENTIONAL: Should be specific headers
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"] # INTENTIONAL: Should be specific origins
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

# Output bucket information file (for demonstration)
# This file will be publicly accessible
resource "aws_s3_object" "readme" {
  bucket       = aws_s3_bucket.backups.id
  key          = "README.txt"
  content      = <<-EOF
    MongoDB Backup Storage
    ======================
    
    This bucket contains daily MongoDB backups from the Wiz Security Lab.
    
    WARNING: This bucket is intentionally public for demonstration purposes.
    DO NOT store real customer data here.
    
    Backup Schedule: Daily at 2:00 AM UTC
    Retention: 30 days (no lifecycle policy configured)
    
    Security Issues:
    - Public read access enabled
    - No encryption at rest
    - No access logging
    - No MFA delete protection
    - Backups may contain credentials
    
    Created: ${timestamp()}
  EOF
  content_type = "text/plain"
  acl          = "public-read" # INTENTIONAL: Public access

  depends_on = [
    aws_s3_bucket_public_access_block.backups,
    aws_s3_bucket_ownership_controls.backups
  ]
}

