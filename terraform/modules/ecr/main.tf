# ECR Repository Module
# Container registry for application images

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Get current AWS account ID
data "aws_caller_identity" "current" {}

# ECR Repository for application container images
resource "aws_ecr_repository" "app" {
  name                 = var.repository_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true # Enable automatic vulnerability scanning
  }

  # INTENTIONAL: No encryption at rest
  # Should use KMS encryption for production
  # encryption_configuration {
  #   encryption_type = "AES256" # or "KMS"
  #   kms_key         = aws_kms_key.ecr.arn
  # }

  tags = merge(
    var.tags,
    {
      Name = var.repository_name
    }
  )
}

# Lifecycle policy to manage image retention
resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 10 images"
        selection = {
          tagStatus     = "any"
          countType     = "imageCountMoreThan"
          countNumber   = 10
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# Repository policy for EKS node access
# INTENTIONAL: Overly permissive policy for lab purposes
# Note: EKS nodes with IAM role already have ECR access via AmazonEC2ContainerRegistryReadOnly policy
# This policy is optional but demonstrates repository-level access control
resource "aws_ecr_repository_policy" "app" {
  repository = aws_ecr_repository.app.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowEKSNodeAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
      }
    ]
  })
}

