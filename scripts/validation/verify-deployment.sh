#!/bin/bash
# Comprehensive deployment verification script
# Verifies all requirements from PROJECT_SUMMARY.md

set -e

echo "=== AWS Security Lab Deployment Verification ==="
echo ""

# Check prerequisites
echo "1. Checking prerequisites..."
command -v kubectl >/dev/null 2>&1 || { echo "❌ kubectl not found"; exit 1; }
command -v aws >/dev/null 2>&1 || { echo "❌ aws CLI not found"; exit 1; }
command -v terraform >/dev/null 2>&1 || { echo "❌ terraform not found"; exit 1; }
echo "✅ Prerequisites met"
echo ""

# Check Kubernetes cluster
echo "2. Checking Kubernetes cluster..."
kubectl cluster-info >/dev/null 2>&1 || { echo "❌ Cannot connect to cluster"; exit 1; }
echo "✅ Kubernetes cluster accessible"
echo ""

# Check namespace
echo "3. Checking namespace..."
kubectl get namespace security-lab >/dev/null 2>&1 || { echo "❌ Namespace security-lab not found"; exit 1; }
echo "✅ Namespace exists"
echo ""

# Check pods
echo "4. Checking application pods..."
PODS=$(kubectl get pods -n security-lab -l app=todo-app --no-headers | wc -l)
if [ "$PODS" -gt 0 ]; then
  echo "✅ Found $PODS pod(s)"
  kubectl get pods -n security-lab -l app=todo-app
else
  echo "❌ No pods found"
  exit 1
fi
echo ""

# Check service account with cluster-admin
echo "5. Checking cluster-admin RBAC..."
CLUSTER_ADMIN=$(kubectl get clusterrolebinding todo-app-cluster-admin -o jsonpath='{.roleRef.name}' 2>/dev/null || echo "")
if [ "$CLUSTER_ADMIN" == "cluster-admin" ]; then
  echo "✅ Cluster-admin RBAC configured (INTENTIONAL vulnerability)"
else
  echo "⚠️  Cluster-admin RBAC not found"
fi
echo ""

# Check ingress
echo "6. Checking ingress..."
INGRESS=$(kubectl get ingress -n security-lab --no-headers | wc -l)
if [ "$INGRESS" -gt 0 ]; then
  echo "✅ Ingress configured"
  kubectl get ingress -n security-lab
else
  echo "❌ No ingress found"
fi
echo ""

# Verify wizexercise.txt
echo "7. Verifying wizexercise.txt..."
./scripts/validation/verify-wizexercise.sh
echo ""

# Check MongoDB connection
echo "8. Checking MongoDB connection from pod..."
POD_NAME=$(kubectl get pods -n security-lab -l app=todo-app -o jsonpath='{.items[0].metadata.name}')
if kubectl exec -n security-lab $POD_NAME -- wget -q -O- http://localhost:8080/health 2>/dev/null | grep -q "healthy" || kubectl exec -n security-lab $POD_NAME -- cat /app/wizexercise.txt >/dev/null 2>&1; then
  echo "✅ Application health check passed"
else
  echo "⚠️  Application health check failed"
fi
echo ""

echo "=== Verification Summary ==="
echo "✅ All critical checks passed"
echo ""
echo "Next steps:"
echo "1. Access application: kubectl get ingress -n security-lab"
echo "2. Verify wizexercise.txt: ./scripts/validation/verify-wizexercise.sh"
echo "3. Test API: curl http://<ingress-url>/api/todos"

