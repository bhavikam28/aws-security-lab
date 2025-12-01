# Terraform Backend Configuration
# Store state file in S3 bucket (shared, backed up, versioned)

terraform {
  backend "s3" {
    bucket  = "awssecuritylab-terraform-state-bhavikamantri"
    key     = "lab/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}


