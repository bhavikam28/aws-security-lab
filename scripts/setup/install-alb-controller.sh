#!/bin/bash
# Install AWS Load Balancer Controller for EKS
# This enables Kubernetes Ingress to automatically create ALBs

set -e

CLUSTER_NAME=${1:-"aws-security-lab-cluster"}
AWS_REGION=${2:-"us-east-1"}

echo "Installing AWS Load Balancer Controller for EKS cluster: $CLUSTER_NAME"

# Step 1: Install the TargetGroupBinding CRDs
echo "Installing TargetGroupBinding CRDs..."
kubectl apply -k "https://github.com/aws/eks-charts/stable/aws-load-balancer-controller//crds?ref=master"

# Step 2: Create IAM policy for Load Balancer Controller (if not exists)
echo "Checking for AWS Load Balancer Controller IAM policy..."
POLICY_ARN=$(aws iam list-policies --query "Policies[?PolicyName=='AWSLoadBalancerControllerIAMPolicy'].Arn" --output text --region $AWS_REGION)

if [ -z "$POLICY_ARN" ]; then
    echo "Creating IAM policy for Load Balancer Controller..."
    # Download policy document
    curl -o iam-policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.7.0/docs/install/iam_policy.json
    # Create policy
    POLICY_ARN=$(aws iam create-policy \
        --policy-name AWSLoadBalancerControllerIAMPolicy \
        --policy-document file://iam-policy.json \
        --query 'Policy.Arn' \
        --output text \
        --region $AWS_REGION)
    echo "Created policy: $POLICY_ARN"
    rm iam-policy.json
else
    echo "Policy already exists: $POLICY_ARN"
fi

# Step 3: Create service account for Load Balancer Controller
echo "Creating service account..."
kubectl create serviceaccount aws-load-balancer-controller -n kube-system --dry-run=client -o yaml | kubectl apply -f -

# Step 4: Create IAM role and attach policy (using IRSA - IAM Roles for Service Accounts)
echo "Setting up IAM role for service account..."
eksctl create iamserviceaccount \
    --cluster=$CLUSTER_NAME \
    --namespace=kube-system \
    --name=aws-load-balancer-controller \
    --attach-policy-arn=$POLICY_ARN \
    --override-existing-serviceaccounts \
    --approve \
    --region=$AWS_REGION

# Step 5: Add EKS Helm chart repository
echo "Adding EKS Helm repository..."
helm repo add eks https://aws.github.io/eks-charts
helm repo update

# Step 6: Install AWS Load Balancer Controller via Helm
echo "Installing AWS Load Balancer Controller..."
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
    -n kube-system \
    --set clusterName=$CLUSTER_NAME \
    --set serviceAccount.create=false \
    --set serviceAccount.name=aws-load-balancer-controller \
    --set region=$AWS_REGION

# Step 7: Verify installation
echo "Waiting for controller to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/aws-load-balancer-controller -n kube-system

echo "✓ AWS Load Balancer Controller installed successfully!"
echo ""
echo "Now you can apply your Ingress resources and ALBs will be created automatically:"
echo "  kubectl apply -f kubernetes/manifests/ingress.yaml"
echo ""
echo "To check the ALB DNS name after applying ingress:"
echo "  kubectl get ingress -n wiz-lab"

