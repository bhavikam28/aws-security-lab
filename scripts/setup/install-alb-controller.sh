#!/bin/bash
# AWS Load Balancer Controller Installation Script
# Run this ONCE after Terraform creates the EKS cluster

set -e

CLUSTER_NAME=${1:-"aws-security-lab-cluster"}
AWS_REGION=${2:-"us-east-1"}

echo "=========================================="
echo "Installing AWS Load Balancer Controller"
echo "Cluster: $CLUSTER_NAME"
echo "Region: $AWS_REGION"
echo "=========================================="

# Step 1: Update kubeconfig
echo "Step 1: Updating kubeconfig..."
aws eks update-kubeconfig --name $CLUSTER_NAME --region $AWS_REGION

# Step 2: Install eksctl if not present
if ! command -v eksctl &> /dev/null; then
    echo "Step 2: Installing eksctl..."
    curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz"
    tar -xzf eksctl_Linux_amd64.tar.gz
    sudo mv eksctl /usr/local/bin/
    rm eksctl_Linux_amd64.tar.gz
    echo "eksctl installed successfully"
else
    echo "Step 2: eksctl already installed"
fi

# Step 3: Install helm if not present
if ! command -v helm &> /dev/null; then
    echo "Step 3: Installing helm..."
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    echo "Helm installed successfully"
else
    echo "Step 3: Helm already installed"
fi

# Step 4: Install the TargetGroupBinding CRDs
echo "Step 4: Installing TargetGroupBinding CRDs..."
kubectl apply -k "https://github.com/aws/eks-charts/stable/aws-load-balancer-controller//crds?ref=master"

# Step 5: Download and create IAM policy
echo "Step 5: Creating IAM policy..."
curl -o iam-policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.7.1/docs/install/iam_policy.json

# Get AWS Account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Check if policy exists
POLICY_ARN=$(aws iam list-policies --query "Policies[?PolicyName=='AWSLoadBalancerControllerIAMPolicy'].Arn" --output text --region $AWS_REGION 2>/dev/null || echo "")

if [ -z "$POLICY_ARN" ]; then
    echo "Creating IAM policy..."
    POLICY_ARN=$(aws iam create-policy \
        --policy-name AWSLoadBalancerControllerIAMPolicy \
        --policy-document file://iam-policy.json \
        --query 'Policy.Arn' \
        --output text \
        --region $AWS_REGION)
    echo "Created policy: $POLICY_ARN"
else
    echo "Policy already exists: $POLICY_ARN"
fi

# Step 6: Create IAM service account
echo "Step 6: Creating IAM service account..."
eksctl create iamserviceaccount \
    --cluster=$CLUSTER_NAME \
    --namespace=kube-system \
    --name=aws-load-balancer-controller \
    --attach-policy-arn=$POLICY_ARN \
    --override-existing-serviceaccounts \
    --region $AWS_REGION \
    --approve

# Step 7: Get the role name and attach additional policies
echo "Step 7: Attaching additional IAM policies..."
ROLE_NAME=$(aws iam list-roles --query "Roles[?contains(RoleName, 'eksctl-${CLUSTER_NAME}') && contains(RoleName, 'aws-load-balancer')].RoleName" --output text 2>/dev/null || echo "")

if [ -n "$ROLE_NAME" ]; then
    echo "Found role: $ROLE_NAME"
    # Attach additional policies (these may already be attached, ignore errors)
    aws iam attach-role-policy --role-name $ROLE_NAME --policy-arn arn:aws:iam::aws:policy/ElasticLoadBalancingFullAccess 2>/dev/null || echo "ElasticLoadBalancingFullAccess already attached"
    aws iam attach-role-policy --role-name $ROLE_NAME --policy-arn arn:aws:iam::aws:policy/AmazonEC2FullAccess 2>/dev/null || echo "AmazonEC2FullAccess already attached"
    echo "Attached additional policies to role: $ROLE_NAME"
else
    echo "Warning: Could not find IAM role for service account. Continuing anyway..."
fi

# Step 8: Add EKS Helm chart repository
echo "Step 8: Adding EKS Helm repository..."
helm repo add eks https://aws.github.io/eks-charts 2>/dev/null || echo "Repository already added"
helm repo update

# Step 9: Get VPC ID for controller configuration
VPC_ID=$(aws eks describe-cluster --name $CLUSTER_NAME --region $AWS_REGION --query "cluster.resourcesVpcConfig.vpcId" --output text)
echo "VPC ID: $VPC_ID"

# Step 10: Install ALB Controller via Helm
echo "Step 10: Installing ALB Controller via Helm..."
# Check if already installed
if helm list -n kube-system | grep -q aws-load-balancer-controller; then
    echo "Controller already installed, upgrading..."
    helm upgrade aws-load-balancer-controller eks/aws-load-balancer-controller \
        -n kube-system \
        --set clusterName=$CLUSTER_NAME \
        --set serviceAccount.create=false \
        --set serviceAccount.name=aws-load-balancer-controller \
        --set region=$AWS_REGION \
        --set vpcId=$VPC_ID
else
    helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
        -n kube-system \
        --set clusterName=$CLUSTER_NAME \
        --set serviceAccount.create=false \
        --set serviceAccount.name=aws-load-balancer-controller \
        --set region=$AWS_REGION \
        --set vpcId=$VPC_ID
fi

# Step 11: Wait for controller to be ready
echo "Step 11: Waiting for controller to be ready..."
kubectl rollout status deployment/aws-load-balancer-controller -n kube-system --timeout=120s || {
    echo "Warning: Controller deployment may still be initializing. Check status with:"
    echo "  kubectl get deployment -n kube-system aws-load-balancer-controller"
}

# Step 12: Verify installation
echo "Step 12: Verifying installation..."
kubectl get deployment -n kube-system aws-load-balancer-controller

echo "=========================================="
echo "AWS Load Balancer Controller installed!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Apply your ingress manifest: kubectl apply -f kubernetes/manifests/ingress.yaml"
echo "2. Wait 2-3 minutes for ALB to be provisioned"
echo "3. Get ALB URL: kubectl get ingress -n security-lab"
echo ""

# Cleanup
rm -f iam-policy.json

