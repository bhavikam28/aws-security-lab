#!/bin/bash
# Script to verify wizexercise.txt exists in running container
# This demonstrates the requirement validation

set -e

NAMESPACE="${NAMESPACE:-security-lab}"
APP_LABEL="${APP_LABEL:-app=todo-app}"

echo "=== Verifying wizexercise.txt in Container ==="
echo ""

# Get pod name
POD_NAME=$(kubectl get pods -n $NAMESPACE -l $APP_LABEL -o jsonpath='{.items[0].metadata.name}')

if [ -z "$POD_NAME" ]; then
  echo "❌ Error: No pods found with label $APP_LABEL in namespace $NAMESPACE"
  exit 1
fi

echo "Found pod: $POD_NAME"
echo ""

# Check if file exists
echo "Checking if wizexercise.txt exists..."
if kubectl exec -n $NAMESPACE $POD_NAME -- test -f /app/wizexercise.txt; then
  echo "✅ wizexercise.txt exists in container"
else
  echo "❌ Error: wizexercise.txt not found in container"
  exit 1
fi

# Display file contents
echo ""
echo "=== Contents of wizexercise.txt ==="
kubectl exec -n $NAMESPACE $POD_NAME -- cat /app/wizexercise.txt

# Verify via API endpoint
echo ""
echo "=== Verifying via API endpoint ==="
SERVICE_URL=$(kubectl get ingress -n $NAMESPACE -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
if [ -n "$SERVICE_URL" ]; then
  echo "Testing API endpoint: http://$SERVICE_URL/wizexercise"
  curl -s "http://$SERVICE_URL/wizexercise" | jq '.' 2>/dev/null || curl -s "http://$SERVICE_URL/wizexercise" || echo "API endpoint not accessible"
else
  echo "Ingress not ready yet"
fi

echo ""
echo "✅ Verification complete!"

