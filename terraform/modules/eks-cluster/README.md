# EKS Cluster Module

This module creates an Amazon EKS cluster with **intentional security misconfigurations** for demonstration purposes.

## ⚠️ CRITICAL: DO NOT USE IN PRODUCTION

This module is designed to demonstrate Kubernetes security vulnerabilities and attack paths.

## Features

- EKS cluster in private subnets
- Public endpoint accessible from 0.0.0.0/0 (INTENTIONAL)
- Node group with IMDSv1 enabled
- Overly permissive IAM roles
- Control plane logging enabled (short retention)

## Intentional Security Vulnerabilities

### 1. Public API Endpoint

- **Public Endpoint**: Accessible from 0.0.0.0/0
  - Attack Vector: API server reconnaissance, version enumeration
  - Combined with node compromise = full cluster access
  - Should restrict to specific CIDR blocks or VPN

### 2. IMDSv1 Enabled on Nodes

- **Instance Metadata Service v1**: Enabled on node instances
  - Attack Vector: SSRF in application → IMDSv1 → steal IAM credentials
  - Real-world: Capital One breach (2019)
  - Should require IMDSv2 only (`http_tokens = "required"`)

### 3. Overly Permissive Node IAM Role

- **PowerUserAccess**: Attached to node role
  - Nodes can read S3, DynamoDB, Secrets Manager
  - Compromise pod → access node credentials → full AWS access
  - Should use least privilege custom policy

### 4. No Secrets Encryption

- **etcd Encryption**: Disabled
  - Kubernetes secrets stored in plaintext in etcd
  - Should enable KMS encryption for etcd

### 5. Short Log Retention

- **CloudWatch Logs**: 7-day retention
  - Should be 90+ days for compliance
  - No KMS encryption for logs

### 6. Node Security Group

- **All Traffic Between Nodes**: Allowed
  - Should use network policies to restrict pod-to-pod traffic
  - Lateral movement after single node compromise

## Usage

```hcl
module "eks" {
  source = "../../modules/eks-cluster"

  cluster_name        = "security-lab-cluster"
  cluster_version     = "1.27"
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  node_instance_type = "t3.medium"
  node_min_size      = 2
  node_max_size      = 4
  node_desired_size  = 2
  key_pair_name      = "security-lab-keypair"

  tags = {
    Environment = "lab"
    Project     = "aws-security-lab"
  }
}
```

## Outputs

- `cluster_id`: EKS cluster ID
- `cluster_endpoint`: API server endpoint
- `cluster_security_group_id`: Cluster security group ID
- `node_security_group_id`: Node security group ID
- `cluster_oidc_issuer_url`: OIDC issuer URL for IRSA

## Production Recommendations

1. **API Endpoint Security**:
   - Restrict public endpoint to specific CIDR blocks
   - Use VPN or bastion for access
   - Enable private endpoint only

2. **Instance Metadata**:
   - Require IMDSv2 only
   - Use launch templates with `http_tokens = "required"`
   - Implement network policies to restrict pod access

3. **IAM Security**:
   - Use least privilege custom policies
   - Remove PowerUserAccess
   - Implement IRSA for pod-level permissions

4. **Encryption**:
   - Enable KMS encryption for etcd
   - Encrypt EBS volumes with KMS
   - Encrypt CloudWatch logs

5. **Logging**:
   - Extend retention to 90+ days
   - Enable KMS encryption
   - Integrate with SIEM

6. **Network Security**:
   - Implement Kubernetes network policies
   - Restrict pod-to-pod communication
   - Use security groups for defense in depth

