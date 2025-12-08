# Kubernetes Manifests

Kubernetes manifests for deploying the Todo Application to Amazon EKS.

## Manifests Overview

| File | Purpose |
|------|---------|
| `namespace.yaml` | Creates the `security-lab` namespace |
| `configmap.yaml` | Application configuration |
| `secret.yaml` | MongoDB credentials and secrets |
| `serviceaccount.yaml` | Service account for pods |
| `rbac.yaml` | RBAC policies for the service account |
| `deployment.yaml` | Application deployment specification |
| `service.yaml` | ClusterIP service for internal access |
| `ingress.yaml` | ALB Ingress for external access |

## Deployment

### Prerequisites

1. EKS cluster deployed via Terraform
2. kubectl configured: `aws eks update-kubeconfig --name aws-security-lab-cluster`
3. ALB Ingress Controller installed
4. ECR repository with application image

### Quick Deploy

```bash
# Apply all manifests
kubectl apply -f namespace.yaml
kubectl apply -f configmap.yaml
kubectl apply -f secret.yaml
kubectl apply -f serviceaccount.yaml
kubectl apply -f rbac.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml
```

### Verify Deployment

```bash
# Check pods
kubectl get pods -n security-lab

# Check services
kubectl get svc -n security-lab

# Check ingress (get ALB URL)
kubectl get ingress -n security-lab

# View logs
kubectl logs -n security-lab -l app=todo-app -f
```

### Access the Application

```bash
# Get ALB DNS name
ALB_URL=$(kubectl get ingress -n security-lab -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
echo "Application URL: http://$ALB_URL"
```

## Configuration

### Update MongoDB IP

The `secret.yaml` contains a placeholder `MONGODB_PRIVATE_IP` that needs to be replaced:

```bash
# Get MongoDB IP from AWS
MONGODB_IP=$(aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=aws-security-lab-mongodb" "Name=instance-state-name,Values=running" \
  --query 'Reservations[0].Instances[0].PrivateIpAddress' \
  --output text)

# Update secret.yaml
sed -i "s/MONGODB_PRIVATE_IP/$MONGODB_IP/g" secret.yaml
```

### Update ECR Repository

The `deployment.yaml` contains a placeholder `PLACEHOLDER_ECR_REPO_URL`:

```bash
# Get ECR URL
ECR_URL=$(aws ecr describe-repositories \
  --repository-names todo-app \
  --query 'repositories[0].repositoryUri' \
  --output text)

# Update deployment.yaml
sed -i "s|PLACEHOLDER_ECR_REPO_URL|$ECR_URL|g" deployment.yaml
```

## Troubleshooting

### Pods not starting

```bash
# Check pod events
kubectl describe pod -n security-lab <pod-name>

# Check logs
kubectl logs -n security-lab <pod-name>
```

### ALB not provisioning

```bash
# Check ALB Controller logs
kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller

# Verify ingress annotations
kubectl get ingress -n security-lab -o yaml
```

### MongoDB connection issues

```bash
# Test connectivity from pod
kubectl exec -n security-lab <pod-name> -- nc -zv <mongodb-ip> 27017

# Check secret values
kubectl get secret -n security-lab todo-app-secret -o yaml
```

## Clean Up

```bash
# Delete all resources
kubectl delete -f ingress.yaml
kubectl delete -f service.yaml
kubectl delete -f deployment.yaml
kubectl delete -f rbac.yaml
kubectl delete -f serviceaccount.yaml
kubectl delete -f secret.yaml
kubectl delete -f configmap.yaml
kubectl delete -f namespace.yaml
```
