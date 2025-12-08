# Security Controls Module

This module implements AWS native security services (CloudTrail, Config, GuardDuty, Security Hub) with **intentional gaps** to demonstrate detection vs prevention capabilities.

## Features

- **CloudTrail**: Multi-region API audit logging
- **AWS Config**: Compliance monitoring with managed rules
- **GuardDuty**: Threat detection
- **Security Hub**: Centralized findings aggregation

## Intentional Security Gaps

### 1. CloudTrail

- **Log Validation**: Disabled
  - Cannot detect log tampering
  - Should enable for integrity verification

- **KMS Encryption**: Disabled
  - Logs stored unencrypted
  - Should use customer-managed KMS keys

- **CloudWatch Integration**: Disabled
  - No real-time monitoring
  - Should forward logs to CloudWatch

### 2. AWS Config

- **Evaluation Frequency**: Long periods (24 hours)
  - Should be 1 hour for critical rules
  - Creates detection delay

- **No Automated Remediation**: Rules only detect, don't prevent
  - Should use Config remediation actions
  - Should use Lambda functions for auto-fix

### 3. GuardDuty

- **S3 Protection**: Disabled
  - Should enable for S3 data event monitoring

- **Finding Frequency**: 15 minutes
  - May be too frequent for cost optimization
  - Balance between detection speed and cost

### 4. Security Hub

- **No Custom Insights**: Only default standards
  - Should create custom insights for organization-specific threats

- **No Automated Response**: Only aggregates findings
  - Should integrate with EventBridge for automated response

## Detection Timeline

This demonstrates why **detection alone is insufficient**:

1. **Resource Created**: Misconfiguration introduced
2. **AWS Config**: Detects in ~15 minutes (evaluation period)
3. **GuardDuty**: May detect in 1-2 hours (if active exploitation)
4. **Security Hub**: Aggregates findings next day
5. **CSPM Tools**: Show complete attack path immediately

## Preventative Controls

The module documents (but doesn't implement) preventative controls:

- **SCP (Service Control Policy)**: Organization-level policy to prevent public S3 buckets
- **AWS Config Remediation**: Automated remediation actions
- **IAM Permission Boundaries**: Prevent privilege escalation

## Usage

```hcl
module "security" {
  source = "../../modules/security-controls"

  project_name          = "aws-security-lab"
  cloudtrail_bucket_name = "security-lab-cloudtrail-logs"
  config_bucket_name     = "security-lab-config-bucket"

  tags = {
    Environment = "lab"
    Project     = "aws-security-lab"
  }
}
```

## Outputs

- `cloudtrail_arn`: CloudTrail ARN
- `config_recorder_name`: Config recorder name
- `guardduty_detector_id`: GuardDuty detector ID
- `security_hub_arn`: Security Hub ARN

## Production Recommendations

1. **CloudTrail**:
   - Enable log file validation
   - Use KMS encryption
   - Forward to CloudWatch Logs
   - Enable data events for all S3 buckets

2. **AWS Config**:
   - Reduce evaluation frequency to 1 hour
   - Implement automated remediation
   - Create custom rules for organization needs

3. **GuardDuty**:
   - Enable S3 protection
   - Enable EKS protection
   - Integrate with SIEM

4. **Security Hub**:
   - Create custom insights
   - Integrate with EventBridge for automation
   - Regular review and action on findings

