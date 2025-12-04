# Outputs for the AWS Security Lab infrastructure

# Network
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

# MongoDB Instance
output "mongodb_public_ip" {
  description = "Public IP address of MongoDB instance"
  value       = module.mongodb.instance_public_ip
}

output "mongodb_private_ip" {
  description = "Private IP address of MongoDB instance (for application connection)"
  value       = module.mongodb.instance_private_ip
}

output "mongodb_ssh_command" {
  description = "SSH command to connect to MongoDB instance"
  value       = module.mongodb.ssh_command
}

output "mongodb_connection_string" {
  description = "MongoDB connection string for application"
  value       = "mongodb://appuser:AppPassword123!@${module.mongodb.instance_private_ip}:27017/${var.mongodb_database}?authSource=${var.mongodb_database}"
  sensitive   = true
}

# EKS Cluster
output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = "${var.project_name}-cluster"
}

output "eks_cluster_endpoint" {
  description = "EKS cluster endpoint"
  value       = module.eks.cluster_endpoint
}

output "kubectl_config_command" {
  description = "Command to configure kubectl"
  value       = "aws eks update-kubeconfig --name ${var.project_name}-cluster --region ${var.aws_region}"
}

# Container Registry
output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr.repository_url
}

# Storage
output "s3_backup_bucket_name" {
  description = "S3 bucket name for MongoDB backups"
  value       = module.storage.bucket_name
}

# Security Controls
output "cloudtrail_arn" {
  description = "CloudTrail ARN"
  value       = module.security.cloudtrail_arn
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID"
  value       = module.security.guardduty_detector_id
}
