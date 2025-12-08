# AWS Security Lab

![AWS](https://img.shields.io/badge/AWS-%23FF9900.svg?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/terraform-%235835CC.svg?style=for-the-badge&logo=terraform&logoColor=white)
![Kubernetes](https://img.shields.io/badge/kubernetes-%23326ce5.svg?style=for-the-badge&logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=for-the-badge&logo=docker&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/github%20actions-%232671E5.svg?style=for-the-badge&logo=githubactions&logoColor=white)
![Go](https://img.shields.io/badge/go-%2300ADD8.svg?style=for-the-badge&logo=go&logoColor=white)

> **A comprehensive AWS security architecture demonstrating cloud infrastructure, DevSecOps pipelines, container security, and production-grade deployment patterns.**

---

## 🎯 Project Overview

This repository showcases advanced cloud security engineering through a production-grade AWS environment. It demonstrates:

- **Infrastructure as Code**: Enterprise-grade Terraform modules with remote state management
- **Cloud Security Architecture**: Multi-tier AWS environment with network isolation
- **Kubernetes Security**: EKS cluster with RBAC configurations and pod security
- **DevSecOps Pipelines**: Automated security scanning in CI/CD workflows
- **Container Security**: Multi-stage Docker builds with vulnerability scanning

---

## 🏗️ Architecture

### High-Level Architecture Diagram

![Architecture Diagram](docs/diagrams/Architecture%20Diagram.png)

```
                              ┌─────────────────┐
                              │    Internet     │
                              └────────┬────────┘
                                       │
                              ┌────────▼────────┐
                              │   Route 53 /    │
                              │   CloudFront    │
                              └────────┬────────┘
                                       │
┌──────────────────────────────────────┼──────────────────────────────────────┐
│                             AWS Cloud│(us-east-1)                           │
│  ┌───────────────────────────────────┼───────────────────────────────────┐  │
│  │                          VPC (10.0.0.0/16)                            │  │
│  │                                   │                                    │  │
│  │   ┌──────────────────────────────▼────────────────────────────────┐   │  │
│  │   │              Public Subnets (10.0.1.0/24, 10.0.2.0/24)        │   │  │
│  │   │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐   │   │  │
│  │   │  │     ALB     │  │ NAT Gateway │  │   MongoDB EC2       │   │   │  │
│  │   │  │  (Ingress)  │  │             │  │   (t3.small)        │   │   │  │
│  │   │  └──────┬──────┘  └─────────────┘  └─────────────────────┘   │   │  │
│  │   └─────────┼─────────────────────────────────────────────────────┘   │  │
│  │             │                                                          │  │
│  │   ┌─────────▼─────────────────────────────────────────────────────┐   │  │
│  │   │           Private Subnets (10.0.10.0/24, 10.0.11.0/24)        │   │  │
│  │   │  ┌────────────────────────────────────────────────────────┐   │   │  │
│  │   │  │                    EKS Cluster                         │   │   │  │
│  │   │  │   ┌─────────┐  ┌─────────┐  ┌─────────┐               │   │   │  │
│  │   │  │   │  Pod 1  │  │  Pod 2  │  │  Pod N  │               │   │   │  │
│  │   │  │   │ todo-app│  │ todo-app│  │ todo-app│               │   │   │  │
│  │   │  │   └─────────┘  └─────────┘  └─────────┘               │   │   │  │
│  │   │  └────────────────────────────────────────────────────────┘   │   │  │
│  │   └───────────────────────────────────────────────────────────────┘   │  │
│  └───────────────────────────────────────────────────────────────────────┘  │
│                                                                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐ │
│  │     ECR     │  │ CloudTrail  │  │ AWS Config  │  │    S3 Buckets       │ │
│  │  (Images)   │  │  (Logging)  │  │(Compliance) │  │ (Backups/State)     │ │
│  └─────────────┘  └─────────────┘  └─────────────┘  └─────────────────────┘ │
└──────────────────────────────────────────────────────────────────────────────┘
```

### Components

| Component | Purpose | Technology |
|-----------|---------|------------|
| **VPC & Networking** | Multi-AZ network isolation | Public/Private Subnets, NAT Gateway, IGW |
| **EKS Cluster** | Container orchestration | Kubernetes, ALB Ingress Controller |
| **EC2 Database** | MongoDB database server | Ubuntu 20.04, MongoDB 4.4 |
| **S3 Storage** | Backups and Terraform state | Encrypted buckets with versioning |
| **ECR** | Container image registry | Docker images with scanning |
| **Security Controls** | Audit and compliance | CloudTrail, AWS Config, VPC Flow Logs |

---

## 🔄 CI/CD Pipelines

This project implements three automated pipelines using GitHub Actions with OIDC authentication (no stored credentials).

### Pipeline 1: Infrastructure Security Scan

![Security Scan Pipeline](docs/diagrams/Infra%20Scan%20Pipeline.png)

**Trigger:** Push events to `terraform/**` paths.

**Workflow Steps:**
- **Checkout Code:** Fetches the latest Terraform configuration from the repository.
- **Checkov Scan:** Policy-as-code checks against CIS benchmarks (103 passed, 70 findings).
- **tfsec Scan:** Terraform-specific static analysis (114 issues detected).
- **Trivy Scan:** IaC vulnerability detection (70 misconfigurations).
- **Generate Report:** Consolidates findings into a comprehensive security report in GitHub Job Summary.

### Pipeline 2: Application Build & Delivery

![Container Build Pipeline](docs/diagrams/Container%20Build%20%20%26%20Deploy.png)

**Trigger:** Push events to `application/**` paths.

**Workflow Steps:**
- **Build:** Creates the Docker image using a multi-stage build process (Golang 1.19 builder → Alpine 3.17 runner).
- **Container Scanning:** Runs triple-threat scan using Trivy, Grype, and Snyk to detect CVEs in OS layers and application dependencies.
- **SBOM Generation:** Generates a Software Bill of Materials using Syft for supply chain visibility.
- **Push:** Uploads the tagged artifact to Amazon ECR.
- **Deploy:** Updates Kubernetes manifests with the new image tag, injects MongoDB connection string from Terraform outputs into Kubernetes Secrets, and performs a rolling update on the EKS cluster.
- **Validation:** Executes `kubectl exec` to verify the presence of the verification file inside the running pod.

### Pipeline 3: Infrastructure Deployment (Terraform)

![Terraform Deploy Pipeline](docs/diagrams/Terrform%20Deploy%20Pipeline.png)

**Trigger:** Push events to `terraform/**` paths.

**Workflow Steps:**
- **Format Check:** Runs `terraform fmt -check` to enforce consistent code formatting standards across all `.tf` files.
- **Validate:** Executes `terraform validate` for syntax verification and internal consistency checks.
- **Infrastructure Security Scanning:** Runs a parallel matrix of three security scanners (Checkov, tfsec, Trivy).
- **Plan:** Generates an execution plan previewing all infrastructure changes and saves to `tfplan` file for deterministic apply.
- **Apply:** Provisions AWS infrastructure including VPC, EKS cluster, EC2 MongoDB, S3 buckets, ECR repository, and IAM roles.
- **Outputs:** Exports critical values (EKS endpoint, MongoDB private IP, ECR URI) consumed by downstream pipelines.

---

## 🚀 Quick Start

### Prerequisites

- AWS Account with appropriate permissions
- AWS CLI configured (`aws configure`)
- Terraform >= 1.6.0
- kubectl >= 1.27
- Docker Desktop
- Git

### Installation

1. **Clone the repository**

```bash
git clone https://github.com/YOUR-USERNAME/aws-security-lab.git
cd aws-security-lab
```

2. **Configure AWS credentials**

```bash
aws configure
# Enter your AWS Access Key ID, Secret Key, and region (us-east-1)
```

3. **Set up Terraform backend** (S3 bucket and DynamoDB table for state)

```bash
# Create S3 bucket for Terraform state
aws s3 mb s3://your-terraform-state-bucket --region us-east-1

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

4. **Deploy infrastructure**

```bash
cd terraform/environments/lab

# Copy and edit variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy (takes ~15-20 minutes)
terraform apply
```

5. **Configure kubectl for EKS**

```bash
aws eks update-kubeconfig --name aws-security-lab-cluster --region us-east-1
kubectl get nodes
```

6. **Deploy application**

```bash
cd kubernetes/manifests
kubectl apply -f .
```

7. **Verify deployment**

```bash
kubectl get pods -n security-lab
kubectl get ingress -n security-lab
```

---

## 📁 Project Structure

```
aws-security-lab/
├── .github/
│   └── workflows/
│       ├── container-build.yml      # Container build & deploy pipeline
│       ├── infrastructure-scan.yml  # Security scanning pipeline
│       └── terraform-deploy.yml     # Infrastructure deployment pipeline
├── application/
│   ├── src/                         # Go application source code
│   │   ├── controllers/             # API controllers
│   │   ├── database/                # MongoDB connection
│   │   ├── models/                  # Data models
│   │   ├── auth/                    # JWT authentication
│   │   └── assets/                  # Frontend HTML/CSS/JS
│   ├── Dockerfile                   # Multi-stage Docker build
│   └── README.md
├── kubernetes/
│   └── manifests/
│       ├── namespace.yaml           # Namespace definition
│       ├── deployment.yaml          # Application deployment
│       ├── service.yaml             # ClusterIP service
│       ├── ingress.yaml             # ALB Ingress
│       ├── secret.yaml              # Application secrets
│       ├── configmap.yaml           # Configuration
│       ├── rbac.yaml                # RBAC policies
│       └── serviceaccount.yaml      # Service account
├── terraform/
│   ├── environments/
│   │   └── lab/                     # Lab environment configuration
│   │       ├── main.tf              # Main configuration
│   │       ├── variables.tf         # Variable definitions
│   │       ├── outputs.tf           # Output values
│   │       └── backend.tf           # S3 backend config
│   └── modules/
│       ├── vpc/                     # VPC module
│       ├── eks-cluster/             # EKS cluster module
│       ├── ec2-database/            # MongoDB EC2 module
│       ├── storage/                 # S3 buckets module
│       ├── ecr/                     # ECR repository module
│       └── security-controls/       # CloudTrail, Config module
├── scripts/
│   ├── setup/                       # Setup scripts
│   ├── validation/                  # Deployment validation
│   └── cleanup/                     # Resource cleanup
└── docs/
    └── diagrams/                    # Architecture diagrams
```

---

## 🛡️ Security Controls

### Implemented Controls

| Control | Type | Purpose |
|---------|------|---------|
| **CloudTrail** | Detective | API audit logging for all AWS API calls |
| **AWS Config** | Detective | Compliance monitoring and configuration tracking |
| **VPC Flow Logs** | Detective | Network traffic analysis |
| **Security Groups** | Preventive | Network access control |
| **IAM Roles** | Preventive | Least privilege access |
| **S3 Encryption** | Preventive | Data protection at rest |

### CI/CD Security

- **OIDC Authentication**: No long-lived credentials stored in GitHub
- **Infrastructure Scanning**: Checkov, tfsec, Trivy for IaC security
- **Container Scanning**: Trivy, Grype, Snyk for vulnerability detection
- **SBOM Generation**: Software Bill of Materials for supply chain security

---

## 🧹 Cleanup

```bash
# Destroy Kubernetes resources
kubectl delete -f kubernetes/manifests/

# Destroy AWS infrastructure
cd terraform/environments/lab
terraform destroy -auto-approve

# Verify all resources deleted
aws ec2 describe-instances --filters "Name=tag:Project,Values=aws-security-lab"
```

---

## 💰 Cost Estimation

| Resource | Monthly Cost (Estimate) |
|----------|------------------------|
| EKS Control Plane | $73 |
| EC2 Nodes (2x t3.small) | $30 |
| EC2 MongoDB (t3.small) | $15 |
| NAT Gateway | $32 |
| ALB | $16-22 |
| S3 Storage | $1-5 |
| **Total** | **~$170-180/month** |

**Tip**: Scale down nodes to 0 and stop EC2 instances when not in use to reduce costs.

---

## 🤝 Contributing

This is a personal portfolio project, but suggestions and improvements are welcome!

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

---

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👤 Author

**Bhavika Mantri**

- Cloud Security Engineer
- Expertise: AWS, Kubernetes, Terraform, DevSecOps, Cloud Architecture

---

## 🙏 Acknowledgments

- AWS Well-Architected Framework
- Kubernetes Security Best Practices
- CIS AWS Foundations Benchmark
- OWASP Cloud Security Project

---

**Built with ☁️ and 🔐 to demonstrate cloud security engineering**
