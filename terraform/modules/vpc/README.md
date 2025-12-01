# VPC Module

This module creates a VPC with public and private subnets for the AWS Security Lab.

## Features

- VPC with DNS support
- Public subnet for internet-facing resources (MongoDB EC2)
- Private subnets (multi-AZ) for EKS cluster
- Internet Gateway for public subnet
- NAT Gateway for private subnet internet access
- VPC Flow Logs enabled

## Security Considerations

### Intentional Gaps (for demonstration):

1. **Single NAT Gateway**: Cost optimization creates single point of failure
2. **VPC Flow Logs**: 
   - No encryption (should use KMS)
   - Short retention (7 days vs 90+ for compliance)
   - No analysis pipeline

### Production Recommendations:

- Deploy NAT Gateway per AZ for high availability
- Enable KMS encryption for flow logs
- Extend retention to 90+ days
- Integrate with SIEM for analysis
- Enable VPC Flow Logs Insights

## Usage

```hcl
module "vpc" {
  source = "../../modules/vpc"

  project_name         = "aws-security-lab"
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
  availability_zones  = ["us-east-1a", "us-east-1b"]
  eks_cluster_name    = "wiz-lab-cluster"

  tags = {
    Environment = "lab"
    Project     = "wiz-exercise"
  }
}
```

## Outputs

- `vpc_id`: VPC ID
- `public_subnet_id`: Public subnet ID
- `private_subnet_ids`: List of private subnet IDs
- `internet_gateway_id`: Internet Gateway ID
- `nat_gateway_id`: NAT Gateway ID

