# EKS Authentication Issue - Complete Analysis & Troubleshooting History

## 🎯 Problem Summary

**Core Issue**: kubectl authentication to EKS cluster fails with `401 Unauthorized` error, despite:
- ✅ Token generation succeeds (1943-1959 chars)
- ✅ Access entry exists in EKS cluster
- ✅ ClusterAdmin policy is associated
- ✅ Cluster endpoint and CA certificate are correct

**Error Message**:
```
error: You must be logged in to the server (the server has asked for the client to provide credentials)
E1203 04:57:15.096131    2441 memcache.go:265] "Unhandled Error" err="couldn't get current server API group list: the server has asked for the client to provide credentials"
```

**Direct API Call Result**:
```json
{
  "kind": "Status",
  "apiVersion": "v1",
  "status": "Failure",
  "message": "Unauthorized",
  "reason": "Unauthorized",
  "code": 401
}
```

---

## 🔍 Root Cause Identified

**Critical Finding**: The EKS access entry has a **broken username** containing a literal template variable:

```
Access entry username: arn:aws:sts::609358370956:assumed-role/GitHubActions-TerraformRole/{{SessionName}}
```

The `{{SessionName}}` was never replaced with an actual value, causing EKS to fail username matching during token validation.

**Why This Breaks Authentication**:
1. When `aws eks get-token` generates a token, it includes the actual session name (e.g., `GitHubActions-Deployment`)
2. EKS tries to match the token's username against the access entry username
3. Token has: `arn:aws:sts::609358370956:assumed-role/GitHubActions-TerraformRole/GitHubActions-Deployment`
4. Access entry has: `arn:aws:sts::609358370956:assumed-role/GitHubActions-TerraformRole/{{SessionName}}`
5. **Mismatch** → 401 Unauthorized

---

## 📋 Complete Troubleshooting History

### Attempt 1: Initial Setup - Using `aws eks update-kubeconfig`
**What we tried**: Using the standard `aws eks update-kubeconfig` command
**Result**: ❌ Failed - exec authenticator wasn't working
**Why**: The exec authenticator (`aws eks get-token`) was generating tokens, but EKS API server was rejecting them

### Attempt 2: Direct Token in Kubeconfig
**What we tried**: Extract token manually and replace exec authenticator with direct token
**Result**: ❌ Failed - Still getting 401
**Why**: Token was valid, but access entry username mismatch

### Attempt 3: Manual Kubeconfig Creation
**What we tried**: Create kubeconfig from scratch using Python/YAML
**Result**: ❌ Failed - YAML syntax errors in GitHub Actions
**Why**: Heredoc syntax conflicts with YAML parsing

### Attempt 4: Python Script via Echo
**What we tried**: Write Python script line-by-line using echo to avoid heredoc issues
**Result**: ❌ Failed - Still 401, but kubeconfig creation worked
**Why**: Kubeconfig was correct, but access entry username was broken

### Attempt 5: Token Extraction Fix
**What we tried**: Use `jq` to extract token from JSON instead of `--query`
**Result**: ❌ Failed - Token extraction worked, but still 401
**Why**: Token format wasn't the issue - access entry username was

### Attempt 6: Access Entry Verification
**What we tried**: Add verification step to check access entry before deployment
**Result**: ⚠️ Partial - Detected the broken username, but didn't fix it
**Why**: Fix logic was in verification step, but access entry was still broken during deployment

### Attempt 7: Base Role ARN Extraction
**What we tried**: Extract base role ARN from assumed role ARN (handle both IAM and STS formats)
**Result**: ✅ Success - Correctly identifies access entry
**Why**: Access entries use base role ARN, not assumed role ARN with session name

### Attempt 8: Auto-Fix in Deployment Step (Current)
**What we tried**: Add logic to detect and fix broken access entry during deployment
**Result**: 🔄 In Progress - Logic added, waiting for next run
**Expected**: Should delete broken access entry, recreate without username, reassociate policy

---

## 🔧 Current Implementation

### Access Entry Detection & Fix Logic

**Location**: `.github/workflows/container-build.yml` - "Deploy to Kubernetes with retry logic" step

**Process**:
1. Extract base role ARN from assumed role ARN
2. Check if access entry exists
3. If exists, check username for `{{SessionName}}` template variable
4. If broken:
   - Disassociate all policies
   - Delete broken access entry
   - Wait 15 seconds
   - Create new access entry (without username - EKS auto-generates)
   - Associate ClusterAdmin policy
   - Wait 30 seconds for propagation
   - Regenerate token

**Code Location**: Lines ~417-520 in `container-build.yml`

---

## 📊 Current State

### What Works ✅
- Token generation: `aws eks get-token` succeeds (1943-1959 chars)
- Access entry exists: Found with base role ARN
- Policy association: ClusterAdmin policy is associated
- Kubeconfig creation: Successfully creates/updates kubeconfig
- Token extraction: Using `jq` to extract token from JSON
- Base role ARN extraction: Correctly converts assumed role → base role ARN

### What Doesn't Work ❌
- kubectl authentication: Still getting 401 Unauthorized
- Direct API calls: 401 with Bearer token
- Access entry username: Contains literal `{{SessionName}}` template variable

### What's Pending 🔄
- Auto-fix logic: Added but not yet executed (waiting for next workflow run)
- Access entry recreation: Should fix the username issue

---

## 🔬 Technical Details

### Access Entry Configuration

**Current (Broken)**:
```json
{
  "principalArn": "arn:aws:iam::609358370956:role/GitHubActions-TerraformRole",
  "username": "arn:aws:sts::609358370956:assumed-role/GitHubActions-TerraformRole/{{SessionName}}",
  "type": "STANDARD",
  "kubernetesGroups": []
}
```

**Expected (Fixed)**:
```json
{
  "principalArn": "arn:aws:iam::609358370956:role/GitHubActions-TerraformRole",
  "username": null,  // EKS will auto-generate based on principal ARN
  "type": "STANDARD",
  "kubernetesGroups": []
}
```

### Token Format

**Token Preview**: `k8s-aws-v1.aHR0cHM6L...`
**Token Length**: 1943-1959 characters
**Token Type**: EKS v1 token (base64-encoded STS token)

**Token Decode Attempt**: Tried to decode JWT to check username/subject
**Result**: Token is not a standard JWT - it's EKS's custom token format

### ARN Formats

**Assumed Role ARN** (what we get from `aws sts get-caller-identity`):
```
arn:aws:sts::609358370956:assumed-role/GitHubActions-TerraformRole/GitHubActions-Deployment
```

**Base Role ARN** (what access entry uses):
```
arn:aws:iam::609358370956:role/GitHubActions-TerraformRole
```

**Conversion Logic**:
```bash
BASE_ROLE_ARN=$(echo "$ASSUMED_ROLE_ARN" | \
  sed 's|arn:aws:sts::|arn:aws:iam::|' | \
  sed 's|assumed-role/\([^/]*\)/.*|role/\1|')
```

---

## 🐛 Known Issues

### Issue 1: Template Variable in Username
**Problem**: Access entry username contains `{{SessionName}}` instead of actual session name
**Root Cause**: Access entry was created with a template variable that wasn't replaced
**Fix**: Delete and recreate access entry without specifying username

### Issue 2: Access Entry Propagation Delay
**Problem**: EKS access entries can take 2-5 minutes to propagate
**Mitigation**: Added 30-second wait after recreation
**Status**: May need to increase wait time if still failing

### Issue 3: Policy Association Timing
**Problem**: Policy must be associated after access entry is created
**Fix**: Explicitly associate ClusterAdmin policy after recreation
**Status**: Implemented in fix logic

---

## 🔄 Workflow Steps (Current)

1. **Verify EKS Access Entry** (runs before deployment)
   - Checks access entry exists
   - Detects broken username
   - Attempts to fix (but may not propagate in time)

2. **Deploy to Kubernetes with retry logic** (main deployment)
   - Generates fresh token
   - Verifies access entry
   - **NEW**: Detects and fixes broken access entry if needed
   - Creates/updates kubeconfig
   - Tests kubectl authentication
   - Applies Kubernetes manifests

---

## 📝 Terraform Configuration

**File**: `terraform/modules/eks-cluster/main.tf`

**Access Entry Resource**:
```hcl
resource "aws_eks_access_entry" "github_actions" {
  count             = var.github_actions_role_arn != "" ? 1 : 0
  cluster_name      = aws_eks_cluster.main.name
  principal_arn     = var.github_actions_role_arn
  kubernetes_groups = []
  type              = "STANDARD"
}
```

**Note**: Terraform doesn't specify a username, which is correct. The broken username must have been created manually or through a different process.

---

## 🎯 Next Steps

1. **Wait for next workflow run** - Auto-fix logic should execute
2. **Monitor logs** - Check if access entry is recreated successfully
3. **Verify username** - Confirm new access entry has correct username (auto-generated)
4. **Test authentication** - kubectl should work after fix

---

## 🔍 Debugging Commands Used

### Check Access Entry
```bash
aws eks describe-access-entry \
  --cluster-name aws-security-lab-cluster \
  --principal-arn "arn:aws:iam::609358370956:role/GitHubActions-TerraformRole" \
  --region us-east-1
```

### List All Access Entries
```bash
aws eks list-access-entries \
  --cluster-name aws-security-lab-cluster \
  --region us-east-1
```

### Generate Token
```bash
aws eks get-token \
  --cluster-name aws-security-lab-cluster \
  --region us-east-1 \
  --output json | jq -r '.status.token'
```

### Test Direct API Call
```bash
curl -k -H "Authorization: Bearer $TOKEN" \
  "${CLUSTER_ENDPOINT}/api/v1/namespaces"
```

---

## 📚 References

- EKS Access Entries: https://docs.aws.amazon.com/eks/latest/userguide/access-entries.html
- EKS Authentication: https://docs.aws.amazon.com/eks/latest/userguide/cluster-auth.html
- AWS CLI EKS Commands: https://docs.aws.amazon.com/cli/latest/reference/eks/

---

## 🎓 Lessons Learned

1. **Access entry usernames must match token usernames exactly** - Template variables break this
2. **Base role ARN vs assumed role ARN** - Access entries use base role ARN
3. **EKS token format** - Not a standard JWT, can't easily decode to check username
4. **Propagation delays** - Access entry changes need time to propagate (30+ seconds)
5. **Auto-fix in deployment** - Better to fix during deployment than in separate verification step

---

**Last Updated**: 2024-12-03
**Status**: Waiting for auto-fix logic to execute on next workflow run

