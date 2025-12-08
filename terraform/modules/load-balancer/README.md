# Load Balancer Module

**NOTE: This module is NOT USED in the current implementation.**

The ALB is created automatically by Kubernetes Ingress Controller when you apply `kubernetes/manifests/ingress.yaml`.

This module is kept for reference only. To use Kubernetes-managed ALB (recommended approach):
1. Install AWS Load Balancer Controller: `./scripts/setup/install-alb-controller.sh`
2. Apply ingress.yaml: `kubectl apply -f kubernetes/manifests/ingress.yaml`
3. ALB will be created automatically

---

## Original Module Description (Not Used)

This module would create an Application Load Balancer (ALB) for exposing the Kubernetes application to the internet.

## Features

- Internet-facing ALB
- HTTP listener (port 80)
- Target group for Kubernetes ingress
- Health checks configured

## Security Considerations

### Intentional Gaps:

1. **No HTTPS**: Only HTTP listener configured
   - Production should use ACM certificate and HTTPS
   - Should redirect HTTP to HTTPS

2. **No Access Logs**: ALB access logging disabled
   - Should enable for security monitoring
   - Should log to S3 with encryption

## Usage

```hcl
module "alb" {
  source = "../../modules/load-balancer"

  project_name     = "aws-security-lab"
  vpc_id          = module.vpc.vpc_id
  public_subnet_ids = [module.vpc.public_subnet_id]

  tags = {
    Environment = "lab"
    Project     = "aws-security-lab"
  }
}
```

## Outputs

- `alb_dns_name`: DNS name of the ALB
- `target_group_arn`: Target group ARN for ingress controller
- `alb_security_group_id`: ALB security group ID

