#!/bin/bash
# Complete cleanup script for AWS Security Lab
# Destroys all resources created by the deployment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "=== AWS Security Lab Cleanup ==="
echo ""
echo "⚠️  WARNING: This will destroy all resources!"
echo ""
read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
  echo "Cleanup cancelled"
  exit 0
fi

# Delete Kubernetes resources
echo "1. Deleting Kubernetes resources..."
if kubectl get namespace security-lab >/dev/null 2>&1; then
  kubectl delete namespace security-lab --wait=true --timeout=5m || true
  echo "✅ Kubernetes resources deleted"
else
  echo "⚠️  Namespace security-lab not found"
fi
echo ""

# Destroy Terraform infrastructure
echo "2. Destroying Terraform infrastructure..."
cd "$PROJECT_ROOT/terraform/environments/lab"

if [ -f terraform.tfstate ] || [ -f .terraform/terraform.tfstate ]; then
  terraform destroy -auto-approve
  echo "✅ Infrastructure destroyed"
else
  echo "⚠️  No Terraform state found"
fi
echo ""

echo "=== Cleanup Complete ==="
echo ""
echo "All resources have been destroyed."
echo "Note: Some resources (S3 buckets, CloudTrail logs) may require manual cleanup."

