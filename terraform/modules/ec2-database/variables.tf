variable "project_name" {
  description = "Name of the project (used for resource naming)"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the instance will be deployed"
  type        = string
}

variable "public_subnet_id" {
  description = "ID of the public subnet for the MongoDB instance"
  type        = string
}

variable "eks_security_group_id" {
  description = "Security group ID of the EKS cluster (for MongoDB access)"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "key_pair_name" {
  description = "Name of the AWS key pair for SSH access"
  type        = string
}

variable "mongodb_version" {
  description = "MongoDB version to install (INTENTIONAL: 4.4.6 is outdated)"
  type        = string
  default     = "4.4.6"
}

variable "mongodb_admin_user" {
  description = "MongoDB admin username"
  type        = string
  default     = "admin"
}

variable "mongodb_admin_pass" {
  description = "MongoDB admin password"
  type        = string
  sensitive   = true
}

variable "mongodb_database" {
  description = "MongoDB database name"
  type        = string
  default     = "securitylab"
}

variable "s3_backup_bucket" {
  description = "S3 bucket name for MongoDB backups"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {}
}

