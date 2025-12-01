variable "project_name" {
  description = "Name of the project (used for resource naming)"
  type        = string
}

variable "cloudtrail_bucket_name" {
  description = "Name of the S3 bucket for CloudTrail logs"
  type        = string
}

variable "config_bucket_name" {
  description = "Name of the S3 bucket for AWS Config"
  type        = string
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {}
}

variable "enable_guardduty" {
  description = "Enable GuardDuty (requires subscription in AWS Console first for Free Tier)"
  type        = bool
  default     = false  # Default to false for Free Tier accounts
}

variable "enable_security_hub" {
  description = "Enable Security Hub (requires subscription in AWS Console first for Free Tier)"
  type        = bool
  default     = false  # Default to false for Free Tier accounts
}

