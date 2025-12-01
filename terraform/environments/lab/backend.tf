# Terraform Backend Configuration
# Store state file in S3 bucket (shared, backed up, versioned)
# 
# BEFORE USING: Create S3 bucket manually (see instructions below)
# Then uncomment and update bucket name below

terraform {
  backend "s3" {
    bucket  = "awssecuritylab-terraform-state-bhavikamantri"
    key     = "lab/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}

# To manually create S3 bucket for state:
# 1. aws s3 mb s3://wiz-terraform-state-<your-unique-name> --region us-east-1
# 2. aws s3api put-bucket-versioning --bucket wiz-terraform-state-<your-unique-name> --versioning-configuration Status=Enabled
# 3. Uncomment lines above and update bucket name
# 4. Run: terraform init -migrate-state

