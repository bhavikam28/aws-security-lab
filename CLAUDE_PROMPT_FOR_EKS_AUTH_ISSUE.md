# Detailed EKS kubectl Authentication Issue - Analysis Request

## Problem Summary

We have a persistent kubectl authentication failure in GitHub Actions when trying to deploy to an AWS EKS cluster. The token generation works, the token works with `curl -k`, but kubectl consistently fails with "the server has asked for the client to provide credentials" error.

## Repository Context

**Repository**: https://github.com/bhavikam28/aws-security-lab
**Workflow File**: `.github/workflows/container-build.yml`
**EKS Cluster**: `aws-security-lab-cluster` in `us-east-1`
**GitHub Actions Role**: `GitHubActions-TerraformRole` (ARN: `arn:aws:iam::609358370956:role/GitHubActions-TerraformRole`)

## What Works ✅

1. **AWS OIDC Authentication**: GitHub Actions successfully assumes the IAM role
2. **EKS Access Entry**: Exists and is properly configured
   - Principal ARN: `arn:aws:iam::609358370956:role/GitHubActions-TerraformRole`
   - Policy: `AmazonEKSClusterAdminPolicy` (cluster-wide admin)
   - Authentication Mode: `API_AND_CONFIG_MAP`
   - Created: 2025-12-01T23:31:46.720000+00:00
3. **Token Generation**: `aws eks get-token` succeeds and returns valid token
4. **Token Validation with curl**: Token works perfectly with `curl -k` (insecure):
   ```bash
   curl -k -H "Authorization: Bearer $TOKEN" "$CLUSTER_ENDPOINT/api/v1"
   # Returns HTTP 200 ✅
   ```

## What Fails ❌

1. **kubectl Authentication**: All kubectl commands fail with:
   ```
   error: You must be logged in to the server (the server has asked for the client to provide credentials)
   E1202 20:07:34.650759 memcache.go:265] "Unhandled Error" err="couldn't get current server API group list: the server has asked for the client to provide credentials"
   ```

2. **kubectl with Embedded Token**: Even when we embed the token directly in kubeconfig (not using exec command), kubectl still fails

3. **Python requests with verify=False**: When we tried using Python `requests` library with `verify=False` (equivalent to `curl -k`), we still get HTTP 401 Unauthorized

4. **CA Cert Verification**: Token works with `curl -k` but fails with proper CA cert verification (`curl --cacert`)

## Solutions We've Tried (All Failed)

### Solution 1: Manual kubeconfig with embedded token
- **What we did**: Created kubeconfig manually with token embedded directly
- **Result**: ❌ kubectl still fails with same error
- **Code location**: Lines 508-526 in `container-build.yml`

### Solution 2: aws eks update-kubeconfig
- **What we did**: Used `aws eks update-kubeconfig` to create exec-based kubeconfig
- **Result**: ❌ kubectl fails because exec command subprocess doesn't inherit AWS credentials
- **Code location**: Lines 361-367 in `container-build.yml`

### Solution 3: Token format validation
- **What we did**: Validated token format (should start with `k8s-aws-v1.`), validated kubeconfig YAML syntax
- **Result**: ✅ Token format is correct, kubeconfig is valid YAML, but kubectl still fails
- **Code location**: Lines 530-534, 584-590 in `container-build.yml`

### Solution 4: Clear kubectl cache
- **What we did**: Cleared `~/.kube/cache/*` and `~/.kube/http-cache/*`
- **Result**: ❌ No improvement

### Solution 5: Test with simpler kubectl commands
- **What we did**: Tried `kubectl auth can-i`, `kubectl version`, `kubectl get namespaces`
- **Result**: ❌ All fail with same authentication error

### Solution 6: Wait for access entry propagation
- **What we did**: Added 30-60 second waits after access entry creation
- **Result**: ❌ No improvement (access entry was created days ago)

### Solution 7: Python requests with verify=False
- **What we did**: Used Python `requests` library with `verify=False` (like `curl -k`)
- **Result**: ❌ Still gets HTTP 401 Unauthorized
- **Code location**: Lines 595-663 in `container-build.yml` (now removed)

### Solution 8: kubectl with --server-side flag
- **What we did**: Tried `kubectl apply --server-side --force-conflicts`
- **Result**: ❌ Still fails at authentication step (before even trying to apply)

### Solution 9: insecure-skip-tls-verify in kubeconfig
- **What we did**: Added `insecure-skip-tls-verify: true` to kubeconfig cluster config
- **Result**: ❌ Still fails (current attempt)

## Key Observations

1. **Token is definitely valid**: Proven by `curl -k` returning HTTP 200
2. **Token format is correct**: Starts with `k8s-aws-v1.`, length ~1950 chars
3. **Access entry is correct**: Policy is associated, authentication mode is correct
4. **kubectl fails during API discovery**: Error happens at "couldn't get current server API group list"
5. **The failure is kubectl-specific**: Same token works with curl but not kubectl
6. **CA cert verification fails**: Token works with `-k` but not with proper cert

## Current Workflow Structure

The workflow has these key steps:

1. **Ensure EKS Access Entry** (Lines 192-347): Creates/verifies access entry and policy association
2. **Configure kubectl for EKS** (Lines 477-617): 
   - Generates token
   - Tests with curl (works ✅)
   - Creates kubeconfig with embedded token
   - Tests kubectl (fails ❌)
   - Sets `KUBECTL_WORKS=false` env var
3. **Deploy using kubectl** (Lines 619-644): Only runs if `KUBECTL_WORKS=true` (never runs)
4. **Deploy using Kubernetes API directly** (Lines 575-680): Fallback that tries kubectl with `--server-side` flag

## Questions for Analysis

1. **Why does the token work with `curl -k` but not with kubectl?**
   - Same token, same endpoint, same Authorization header
   - Is there something kubectl does differently during API discovery?

2. **Why does Python requests fail even with `verify=False`?**
   - Should be equivalent to `curl -k`
   - Is there a difference in how the Authorization header is sent?

3. **Is there a kubectl version issue?**
   - We're using `azure/setup-kubectl@v3`
   - Could there be a compatibility issue with EKS tokens?

4. **Is the access entry username format causing issues?**
   - Access entry shows: `username: "arn:aws:sts::609358370956:assumed-role/GitHubActions-TerraformRole/{{SessionName}}"`
   - Does kubectl handle this differently than curl?

5. **Could this be a timing/propagation issue?**
   - Access entry was created days ago, so propagation shouldn't be the issue
   - But maybe there's a cache somewhere?

6. **Should we use a different authentication method?**
   - EKS Access Entries are the new method (replacing aws-auth ConfigMap)
   - Is kubectl fully compatible with Access Entries?

## What We Need

1. **Root cause analysis**: Why kubectl fails when curl works
2. **Working solution**: A method that actually works in GitHub Actions
3. **Alternative approach**: If kubectl can't work, what's the best alternative for CI/CD?

## Additional Context

- **Assignment requirement**: Must be able to demonstrate kubectl during presentation (but doesn't require it to work in CI/CD)
- **Current workaround**: We're trying to use kubectl with `--server-side` flag as fallback
- **Goal**: Get the deployment working, even if kubectl auth is imperfect

## Files to Review

1. `.github/workflows/container-build.yml` - Main workflow file
2. `terraform/modules/eks-cluster/main.tf` - EKS cluster configuration
3. `kubernetes/manifests/*.yaml` - Kubernetes manifests to deploy

Please analyze the codebase and provide:
1. Root cause of why kubectl fails when curl works
2. A working solution (preferably using kubectl, but open to alternatives)
3. Explanation of why previous solutions didn't work

