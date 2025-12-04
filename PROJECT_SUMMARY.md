# AWS Security Lab - Project Summary

## Overview

This is a comprehensive AWS security architecture project demonstrating cloud security concepts, vulnerability analysis, and DevSecOps best practices. It serves as a portfolio project showcasing expertise in:

- **Infrastructure as Code (IaC)**: Enterprise-grade Terraform modules
- **Cloud Security Architecture**: Multi-tier AWS environment design
- **Kubernetes Security**: EKS deployment with security configurations
- **DevSecOps**: Automated CI/CD pipelines with security scanning
- **Attack Path Analysis**: Security vulnerability documentation

## Architecture

The project implements a two-tier web application:

**Components:**
- **Load Balancer (ALB)**: Internet-facing entry point
- **EKS Cluster**: Kubernetes in private subnets
- **MongoDB VM**: Database server on EC2
- **S3 Storage**: Automated backup storage
- **Security Controls**: CloudTrail, AWS Config, GuardDuty

**Traffic Flow:**
1. Internet → AWS Application Load Balancer
2. ALB → Kubernetes Ingress Controller
3. Pods → MongoDB (private connectivity)
4. MongoDB → S3 (automated backups)

## Key Features

### Infrastructure
- VPC with public/private subnet architecture
- EKS cluster with managed node groups
- EC2 instance with MongoDB
- S3 buckets for backups and logs

### Security Controls
- CloudTrail for API audit logging
- AWS Config rules for compliance
- IAM roles with defined permissions
- Security groups for network isolation

### CI/CD Pipelines
- Infrastructure deployment pipeline (Terraform)
- Container build and deploy pipeline
- Security scanning (Checkov, tfsec, Trivy)
- SBOM generation

### Container Security
- Multi-stage Docker builds
- Vulnerability scanning
- ECR image repository
- Kubernetes RBAC

## Technologies Used

| Category | Technologies |
|----------|-------------|
| Cloud | AWS (EKS, EC2, S3, ALB, IAM, VPC) |
| IaC | Terraform |
| Container | Docker, Kubernetes |
| CI/CD | GitHub Actions |
| Security | Checkov, tfsec, Trivy, Grype |
| Backend | Go, Gin Framework |
| Database | MongoDB |

## Author

**Bhavika Mantri**
- Cloud Security Engineer
- AWS Architecture & DevSecOps

---

This project demonstrates production-grade cloud security engineering practices.
