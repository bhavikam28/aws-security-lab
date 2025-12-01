variable "project_name" {
  description = "Name of the project (used for resource naming)"
  type        = string
}

variable "bucket_name" {
  description = "Name of the S3 bucket for MongoDB backups"
  type        = string
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {}
}

