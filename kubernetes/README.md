# Kubernetes Manifests

Kubernetes manifests for deploying the Todo Application to EKS.

## ⚠️ CRITICAL: Intentional Security Misconfigurations

These manifests contain **intentional security vulnerabilities** for demonstration purposes:

### 1. Cluster-Admin RBAC

- **Service Account**: Bound to `cluster-admin` ClusterRole
- **Impact**: Pod can read all secrets, modify RBAC, create privileged pods
- **Attack Vector**: Extract service account token → access Kubernetes API → full cluster control

### 2. Privileged Container

- **Security Context**: `privileged: true`, `runAsUser: 0`
- **Impact**: Container escape to host
- **Attack Vector**: Mount docker.sock → escape to host → access node IAM role

### 3. Secrets in Environment Variables

- **Configuration**: MongoDB credentials in env vars
- **Impact**: Visible in pod spec, logs, and process list
- **Should Use**: Kubernetes secrets with proper access control

### 4. No Resource Limits

- **Configuration**: No CPU/memory limits
- **Impact**: Resource exhaustion attacks
- **Should Set**: Appropriate requests and limits

### 5. No Health Checks

- **Configuration**: No liveness/readiness probes
- **Impact**: Unhealthy pods not detected
- **Should Add**: HTTP health checks

### 6. Docker Socket Mount

- **Configuration**: `/var/run/docker.sock` mounted
- **Impact**: Container escape vector
- **Should Remove**: Never mount docker.sock

## Deployment

### Prerequisites

1. EKS cluster deployed
2. kubectl configured: `aws eks update-kubeconfig --name <cluster-name>`
3. ALB Ingress Controller installed
4. ECR repository URL updated in deployment.yaml

### Steps

1. **Update MongoDB IP** in `secret.yaml`:
   ```bash
   # Get MongoDB private IP from Terraform output
   MONGODB_IP=$(terraform output -raw mongodb_private_ip)
   # Update secret.yaml with actual IP
   ```

2. **Update ECR URL** in `deployment.yaml`:
   ```bash
   # Get ECR URL from Terraform output
   ECR_URL=$(terraform output -raw ecr_repository_url)
   # Replace PLACEHOLDER_ECR_REPO_URL in deployment.yaml
   ```

3. **Deploy manifests**:
   ```bash
   kubectl apply -f namespace.yaml
   kubectl apply -f configmap.yaml
   kubectl apply -f secret.yaml
   kubectl apply -f serviceaccount.yaml
   kubectl apply -f rbac.yaml
   kubectl apply -f deployment.yaml
   kubectl apply -f service.yaml
   kubectl apply -f ingress.yaml
   ```

4. **Verify deployment**:
   ```bash
   kubectl get pods -n security-lab
   kubectl get ingress -n security-lab
   kubectl get svc -n security-lab
   ```

5. **Verify wizexercise.txt**:
   ```bash
   POD_NAME=$(kubectl get pods -n security-lab -l app=todo-app -o jsonpath='{.items[0].metadata.name}')
   kubectl exec -n security-lab $POD_NAME -- cat /app/wizexercise.txt
   ```

## Production Recommendations

1. **RBAC**: Use least privilege roles (specific resource permissions)
2. **Security Context**: Non-root user, no privileged mode, drop all capabilities
3. **Secrets**: Use external secret management (AWS Secrets Manager)
4. **Resource Limits**: Set appropriate CPU/memory requests and limits
5. **Health Checks**: Implement liveness and readiness probes
6. **Network Policies**: Restrict pod-to-pod communication
7. **Pod Security Standards**: Enforce restricted pod security standards

