#!/bin/bash
# Script to verify deployment file exists in running container
# This validates the container build and deployment process

set -e

NAMESPACE="${NAMESPACE:-security-lab}"
APP_LABEL="${APP_LABEL:-app=todo-app}"

echo "=== Verifying Deployment File in Container ==="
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
echo "Checking if verification.txt exists..."
if kubectl exec -n $NAMESPACE $POD_NAME -- test -f /app/verification.txt; then
  echo "✅ verification.txt exists in container"
else
  echo "❌ Error: verification.txt not found in container"
  exit 1
fi

# Display file contents
echo ""
echo "=== Contents of verification.txt ==="
kubectl exec -n $NAMESPACE $POD_NAME -- cat /app/verification.txt

# Verify via API endpoint
echo ""
echo "=== Verifying via API endpoint ==="
SERVICE_URL=$(kubectl get ingress -n $NAMESPACE -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
if [ -n "$SERVICE_URL" ]; then
  echo "Testing API endpoint: http://$SERVICE_URL/verify"
  curl -s "http://$SERVICE_URL/verify" | jq '.' 2>/dev/null || curl -s "http://$SERVICE_URL/verify" || echo "API endpoint not accessible"
else
  echo "Ingress not ready yet"
fi

echo ""
echo "✅ Verification complete!"
