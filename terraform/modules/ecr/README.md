# ECR Module

This module creates an Amazon ECR repository for container images.

## Features

- ECR repository with image scanning enabled
- Lifecycle policy for image retention
- Repository policy for EKS node access

## Usage

```hcl
module "ecr" {
  source = "../../modules/ecr"

  repository_name = "todo-app"

  tags = {
    Environment = "lab"
    Project     = "aws-security-lab"
  }
}
```

## Outputs

- `repository_url`: ECR repository URL
- `repository_arn`: ECR repository ARN
- `repository_name`: ECR repository name

