# Main Terraform Configuration for AWS Security Lab
# This file composes all modules to create the complete infrastructure
# Updated: IAM permissions fix applied - Instance Profile and OIDC Provider permissions added
# Recovery: Recreating destroyed resources (MongoDB instance and EKS node group)

# Random ID for unique resource names
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# VPC Module
module "vpc" {
  source = "../../modules/vpc"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  eks_cluster_name     = "${var.project_name}-cluster"

  tags = var.tags
}

# ECR Module
module "ecr" {
  source = "../../modules/ecr"

  repository_name = var.ecr_repository_name

  tags = var.tags
}

# Storage Module (S3 for MongoDB backups)
module "storage" {
  source = "../../modules/storage"

  project_name = var.project_name
  bucket_name  = "${var.project_name}-mongodb-backups-${random_id.bucket_suffix.hex}"

  tags = var.tags
}

# EKS Cluster Module
module "eks" {
  source = "../../modules/eks-cluster"

  cluster_name            = "${var.project_name}-cluster"
  cluster_version         = var.eks_cluster_version
  vpc_id                  = module.vpc.vpc_id
  private_subnet_ids      = module.vpc.private_subnet_ids
  node_instance_type      = var.eks_node_instance_type
  node_min_size           = var.eks_node_min_size
  node_max_size           = var.eks_node_max_size
  node_desired_size       = var.eks_node_desired_size
  key_pair_name           = var.key_pair_name
  github_actions_role_arn = var.github_actions_role_arn

  tags = var.tags
}

# EC2 MongoDB Database Module
module "mongodb" {
  source = "../../modules/ec2-database"

  project_name          = var.project_name
  vpc_id                = module.vpc.vpc_id
  public_subnet_id      = module.vpc.public_subnet_id
  eks_security_group_id = module.eks.cluster_security_group_id
  instance_type         = var.ec2_instance_type
  key_pair_name         = var.key_pair_name
  mongodb_version       = var.mongodb_version
  mongodb_admin_user    = var.mongodb_admin_user
  mongodb_admin_pass    = var.mongodb_admin_pass
  mongodb_database      = var.mongodb_database
  s3_backup_bucket      = module.storage.bucket_name
  aws_region            = var.aws_region

  tags = var.tags
}

# Load Balancer
# NOTE: ALB is created automatically by Kubernetes Ingress Controller
# When you apply kubernetes/manifests/ingress.yaml, the AWS Load Balancer Controller
# will automatically create an ALB. 

# The ALB Ingress Controller must be installed in the EKS cluster first:
# See scripts/setup/install-alb-controller.sh for installation instructions

# Security Controls Module
module "security" {
  source = "../../modules/security-controls"

  project_name           = var.project_name
  cloudtrail_bucket_name = "${var.project_name}-cloudtrail-${random_id.bucket_suffix.hex}"
  config_bucket_name     = "${var.project_name}-config-${random_id.bucket_suffix.hex}"

  # Disable GuardDuty and Security Hub by default for Free Tier accounts
  # Enable them manually in AWS Console first if you want to use them
  enable_guardduty    = false # Set to true if you've enabled GuardDuty in AWS Console
  enable_security_hub = false # Set to true if you've enabled Security Hub in AWS Console

  tags = var.tags
}

