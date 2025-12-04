#!/bin/bash
# Complete deployment script for AWS Security Lab
# This script automates the entire deployment process

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "=== AWS Security Lab Deployment ==="
echo ""

# Check prerequisites
echo "1. Checking prerequisites..."
command -v terraform >/dev/null 2>&1 || { echo "❌ terraform not found"; exit 1; }
command -v aws >/dev/null 2>&1 || { echo "❌ aws CLI not found"; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "❌ kubectl not found"; exit 1; }
echo "✅ Prerequisites met"
echo ""

# Deploy infrastructure
echo "2. Deploying infrastructure with Terraform..."
cd "$PROJECT_ROOT/terraform/environments/lab"

if [ ! -f terraform.tfvars ]; then
  echo "⚠️  terraform.tfvars not found. Copying from example..."
  cp terraform.tfvars.example terraform.tfvars
  echo "⚠️  Please edit terraform.tfvars with your values before continuing"
  exit 1
fi

terraform init
terraform plan -out=tfplan
echo ""
read -p "Review the plan above. Continue with apply? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
  echo "Deployment cancelled"
  exit 1
fi

terraform apply tfplan
echo "✅ Infrastructure deployed"
echo ""

# Get outputs
echo "3. Getting infrastructure outputs..."
MONGODB_IP=$(terraform output -raw mongodb_private_ip)
ECR_URL=$(terraform output -raw ecr_repository_url)
CLUSTER_NAME=$(terraform output -raw eks_cluster_name)
echo "MongoDB IP: $MONGODB_IP"
echo "ECR URL: $ECR_URL"
echo "Cluster: $CLUSTER_NAME"
echo ""

# Configure kubectl
echo "4. Configuring kubectl..."
AWS_REGION=$(terraform output -raw aws_region || echo "us-east-1")
aws eks update-kubeconfig --name "$CLUSTER_NAME" --region "$AWS_REGION"
echo "✅ kubectl configured"
echo ""

# Update Kubernetes manifests
echo "5. Updating Kubernetes manifests..."
cd "$PROJECT_ROOT/kubernetes/manifests"

# Update MongoDB IP in secret
sed -i.bak "s/MONGODB_PRIVATE_IP/$MONGODB_IP/g" secret.yaml

# Update ECR URL in deployment
sed -i.bak "s|PLACEHOLDER_ECR_REPO_URL|$ECR_URL|g" deployment.yaml

echo "✅ Manifests updated"
echo ""

# Deploy Kubernetes resources
echo "6. Deploying Kubernetes resources..."
kubectl apply -f namespace.yaml
kubectl apply -f configmap.yaml
kubectl apply -f secret.yaml
kubectl apply -f serviceaccount.yaml
kubectl apply -f rbac.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml
echo "✅ Kubernetes resources deployed"
echo ""

# Wait for deployment
echo "7. Waiting for deployment to be ready..."
kubectl wait --for=condition=available --timeout=5m deployment/todo-app -n security-lab
echo "✅ Deployment ready"
echo ""

# Verify deployment
echo "8. Running verification..."
cd "$PROJECT_ROOT"
./scripts/validation/verify-deployment.sh

echo ""
echo "=== Deployment Complete ==="
echo ""
echo "Application URL:"
kubectl get ingress -n security-lab -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}'
echo ""

