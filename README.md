# AWS Security Lab

![AWS](https://img.shields.io/badge/AWS-%23FF9900.svg?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/terraform-%235835CC.svg?style=for-the-badge&logo=terraform&logoColor=white)
![Kubernetes](https://img.shields.io/badge/kubernetes-%23326ce5.svg?style=for-the-badge&logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=for-the-badge&logo=docker&logoColor=white)

> **A comprehensive AWS security architecture demonstrating cloud vulnerabilities, attack path analysis, privilege escalation vectors, and detection engineering.**

---

## 🎯 Project Overview

This repository showcases advanced cloud security engineering through a production-grade AWS environment that intentionally includes security misconfigurations for educational and demonstration purposes. It demonstrates:

- **Infrastructure as Code**: Enterprise-grade Terraform modules
- **Cloud Security Architecture**: Multi-tier AWS environment with network isolation
- **Kubernetes Security**: EKS cluster with RBAC configurations
- **Attack Path Analysis**: Complete exploitation chains with detailed documentation
- **Detection Engineering**: Native AWS security controls and monitoring
- **DevSecOps**: Automated security scanning in CI/CD pipelines

### 🎓 Learning Outcomes

- Understanding real-world cloud security vulnerabilities
- IAM privilege escalation techniques
- Kubernetes RBAC exploitation
- Network security architecture
- Security control implementation and limitations
- Attack surface analysis methodology

---

## 🏗️ Architecture

### High-Level Design

```
Internet
   ↓
Load Balancer (ALB)
   ↓
┌─────────────────────────────────────┐
│           VPC (10.0.0.0/16)         │
│                                     │
│  Public Subnet    Private Subnets  │
│  ┌──────────┐    ┌──────────────┐  │
│  │ Database │    │ EKS Cluster  │  │
│  │   EC2    │←───│  Kubernetes  │  │
│  └────┬─────┘    └──────────────┘  │
│       │                             │
│       ↓                             │
│  ┌──────────┐                       │
│  │ S3 Backup│                       │
│  └──────────┘                       │
└─────────────────────────────────────┘
```

### Components

| Component | Purpose | Security Focus |
|-----------|---------|----------------|
| VPC & Networking | Multi-AZ network isolation | Network exposure, flow logs |
| EC2 Database | MongoDB instance | Outdated software, public access |
| EKS Cluster | Kubernetes container platform | RBAC, pod security |
| S3 Storage | Backup storage | Public access, encryption |
| Security Controls | CloudTrail, Config, GuardDuty | Detection vs prevention |

---

## ⚠️ Intentional Security Issues

This lab includes **documented security vulnerabilities** for educational purposes:

### 1. Network Exposure

- ✗ SSH accessible from internet (0.0.0.0/0)
- ✗ Database port exposed publicly
- ✗ No network segmentation controls

### 2. Identity & Access Management

- ✗ Overly permissive IAM roles (ec2:*, iam:PassRole)
- ✗ Privilege escalation paths
- ✗ No permission boundaries

### 3. Kubernetes Security

- ✗ Cluster-admin privileges on application pods
- ✗ Privileged containers
- ✗ Secrets in environment variables

### 4. Data Protection

- ✗ Public S3 buckets
- ✗ Unencrypted storage
- ✗ Hardcoded credentials

### 5. Software Vulnerabilities

- ✗ Outdated operating system (Ubuntu 20.04)
- ✗ Vulnerable database version (MongoDB 4.4.x)
- ✗ Unpatched container images

Each vulnerability includes:

- Attack vector documentation
- Exploitation steps
- Real-world CVE references
- Business impact analysis
- Remediation guidance

---

## 🚀 Quick Start

### Prerequisites

- AWS Account (with appropriate permissions)
- AWS CLI configured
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
   # Enter your AWS Access Key ID, Secret Key, and region
```

3. **Set up environment variables**

```bash
   cp .env.example .env
   # Edit .env with your specific values
```

4. **Deploy infrastructure**

```bash
   cd terraform/environments/lab
   
   # Copy and edit variables
   cp terraform.tfvars.example terraform.tfvars
   
   # Initialize Terraform
   terraform init
   
   # Review the plan
   terraform plan
   
   # Deploy (takes ~15-20 minutes)
   terraform apply
```

5. **Configure kubectl for EKS**

```bash
   aws eks update-kubeconfig --name <cluster-name> --region <region>
   kubectl get nodes
```

6. **Deploy application**

```bash
   cd ../../../kubernetes/manifests
   kubectl apply -f .
```

7. **Verify deployment**

```bash
   kubectl get pods
   kubectl get ingress
```

---

## 📚 Documentation

- **[Architecture Overview](docs/architecture/overview.md)** - Detailed system design
- **[Security Analysis](docs/security-analysis/vulnerabilities.md)** - Vulnerability deep-dives
- **[Attack Paths](docs/security-analysis/attack-paths.md)** - Exploitation scenarios
- **[Deployment Guide](docs/guides/deployment.md)** - Step-by-step setup
- **[Demonstration Guide](docs/guides/demonstration.md)** - How to present this project

---

## 🔍 Security Analysis

### Attack Path Example

```
1. Internet Reconnaissance
   ↓ (Port scan discovers SSH)
   
2. SSH Brute Force / CVE Exploitation
   ↓ (Gain access to EC2 instance)
   
3. IAM Role Compromise
   ↓ (Extract temporary credentials)
   
4. Privilege Escalation
   ↓ (Use iam:PassRole to create admin instance)
   
5. Lateral Movement to EKS
   ↓ (Access Kubernetes cluster)
   
6. Pod Compromise
   ↓ (Exploit cluster-admin RBAC)
   
7. Data Exfiltration
   ↓ (Access public S3 backups)
```

See [Attack Paths Documentation](docs/security-analysis/attack-paths.md) for complete analysis.

---

## 🛡️ Security Controls

### Implemented Controls

| Control | Type | Purpose | Effectiveness |
|---------|------|---------|---------------|
| CloudTrail | Detective | API audit logging | High (if monitored) |
| AWS Config | Detective | Compliance monitoring | Medium (15min delay) |
| GuardDuty | Detective | Threat detection | Medium (post-incident) |
| Security Hub | Aggregation | Centralized findings | Low (without action) |
| VPC Flow Logs | Detective | Network forensics | Low (requires analysis) |

### Detection Gaps

This lab demonstrates why **detection alone is insufficient**:

- Config rules detect issues ~15 minutes after creation
- GuardDuty alerts on active exploitation (too late)
- Security Hub aggregates but doesn't prevent
- No automated remediation

---

## 🔄 CI/CD Pipelines

### Infrastructure Pipeline

- Terraform format validation
- Security scanning (Checkov, tfsec, Trivy)
- Plan generation and review
- Automated deployment

### Container Pipeline

- Docker image build
- Multi-scanner analysis (Trivy, Grype, Snyk)
- Vulnerability reporting
- ECR push and deployment

---

## 📊 Project Structure

```
aws-security-lab/
├── terraform/          # Infrastructure as Code
├── kubernetes/         # Container orchestration
├── application/        # Sample application
├── scripts/           # Automation scripts
└── docs/              # Comprehensive documentation
```

---

## 🎯 Use Cases

This project is ideal for:

- **Security Engineers**: Understanding cloud attack vectors
- **DevOps Teams**: Implementing security in IaC
- **Cloud Architects**: Designing secure architectures
- **Penetration Testers**: Learning cloud exploitation
- **Hiring Managers**: Evaluating candidate expertise
- **Students**: Learning cloud security concepts

---

## ⚠️ Important Disclaimer

**This infrastructure contains intentional security vulnerabilities.**

- ❌ DO NOT deploy in production AWS accounts
- ❌ DO NOT use with real customer data
- ❌ DO NOT connect to corporate networks
- ✅ Use in isolated demo/training accounts only
- ✅ Destroy resources when not in use (costs apply)

Estimated AWS costs: $50-100/month if left running.

---

## 🧹 Cleanup

```bash
# Destroy Kubernetes resources
kubectl delete -f kubernetes/manifests/

# Destroy AWS infrastructure
cd terraform/environments/lab
terraform destroy

# Verify all resources deleted
aws ec2 describe-instances --filters "Name=tag:Project,Values=aws-security-lab"
```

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

**Bhavika's Brother-in-Law**

- Cloud Security Engineer
- AWS Certified Solutions Architect Professional
- Expertise: Cloud Security, Kubernetes, DevSecOps

---

## 🙏 Acknowledgments

- AWS Security Best Practices documentation
- Kubernetes Security documentation
- OWASP Cloud Security Project
- CIS AWS Foundations Benchmark

---

## 📬 Contact

For questions about this project, feel free to open an issue or reach out via LinkedIn.

---

**Built with ☁️ and 🔐 to advance cloud security knowledge**
