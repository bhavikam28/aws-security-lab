# Security Controls Module
# Implements AWS native security services with intentional gaps for demonstration
# Shows detection vs prevention capabilities

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# S3 Bucket for CloudTrail logs
resource "aws_s3_bucket" "cloudtrail" {
  bucket = var.cloudtrail_bucket_name

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-cloudtrail-logs"
    }
  )
}

# INTENTIONAL: No encryption on CloudTrail bucket
# Should use KMS encryption
# resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail" {
#   ...
# }

# CloudTrail - API Audit Logging
# INTENTIONAL: Log validation disabled, no KMS encryption
resource "aws_cloudtrail" "main" {
  name           = "${var.project_name}-cloudtrail"
  s3_bucket_name = aws_s3_bucket.cloudtrail.id

  # COST SAVING: Single region only (was multi-region = expensive!)
  is_multi_region_trail = false

  # COST SAVING: Disable global service events
  include_global_service_events = false

  # INTENTIONAL: Log file validation disabled
  # Should enable to detect tampering
  enable_log_file_validation = false

  # INTENTIONAL: No KMS encryption
  # kms_key_id = aws_kms_key.cloudtrail.arn

  # COST SAVING: Disable data events (was logging EVERY S3 operation!)
  # Data events are VERY expensive - can cost $10-20/day
  # event_selector {
  #   read_write_type                  = "All"
  #   include_management_events        = true
  #   exclude_management_event_sources = []
  #
  #   data_resource {
  #     type   = "AWS::S3::Object"
  #     values = ["${aws_s3_bucket.cloudtrail.arn}/*"]
  #   }
  # }

  # INTENTIONAL: No CloudWatch Logs integration
  # Should forward logs to CloudWatch for real-time monitoring
  # cloud_watch_logs_group_arn = aws_cloudwatch_log_group.cloudtrail.arn
  # cloud_watch_logs_role_arn  = aws_iam_role.cloudtrail_cloudwatch.arn

  depends_on = [aws_s3_bucket_policy.cloudtrail]

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-cloudtrail"
    }
  )
}

# S3 Bucket Policy for CloudTrail
resource "aws_s3_bucket_policy" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail.arn
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = "arn:aws:cloudtrail:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:trail/${var.project_name}-cloudtrail"
          }
        }
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail.arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl"  = "bucket-owner-full-control"
            "AWS:SourceArn" = "arn:aws:cloudtrail:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:trail/${var.project_name}-cloudtrail"
          }
        }
      }
    ]
  })
}

# Data sources
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# AWS Config - Compliance Monitoring
# COST SAVING: Disabled entirely to save $0.65/day
# For demo purposes, we can show Config rules without the recorder running
# INTENTIONAL: Long evaluation periods, no automated remediation
# resource "aws_config_configuration_recorder" "main" {
#   name     = "${var.project_name}-config-recorder"
#   role_arn = aws_iam_role.config.arn
#
#   recording_group {
#     all_supported                 = true
#     include_global_resource_types = true
#   }
# }

# S3 Bucket for Config
resource "aws_s3_bucket" "config" {
  bucket = var.config_bucket_name

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-config"
    }
  )
}

# S3 Bucket Policy for Config Delivery Channel
resource "aws_s3_bucket_policy" "config" {
  bucket = aws_s3_bucket.config.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSConfigDelivery"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.config.arn}/config/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      },
      {
        Sid    = "AWSConfigDeliveryList"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.config.arn
      }
    ]
  })
}

# Config Delivery Channel
# COST SAVING: Disabled with recorder
# resource "aws_config_delivery_channel" "main" {
#   name           = "${var.project_name}-config-delivery"
#   s3_bucket_name = aws_s3_bucket.config.id
#   s3_key_prefix  = "config"
#
#   # INTENTIONAL: No SNS topic for notifications
#   # sns_topic_arn = aws_sns_topic.config.arn
#
#   depends_on = [aws_s3_bucket_policy.config]
# }

# Start Config Recorder
# COST SAVING: Disabled with recorder
# resource "aws_config_configuration_recorder_status" "main" {
#   name       = aws_config_configuration_recorder.main.name
#   is_enabled = true
#   depends_on = [aws_config_delivery_channel.main]
# }

# Config Rules - Detective Controls
# These rules will detect the misconfigurations we've created

# Rule 1: Detect SSH exposed to 0.0.0.0/0
resource "aws_config_config_rule" "restricted_ssh" {
  name = "${var.project_name}-restricted-ssh"

  source {
    owner             = "AWS"
    source_identifier = "INCOMING_SSH_DISABLED"
  }

  # COST SAVING: Config recorder disabled, so rules won't work but that's OK for cost savings
  # depends_on = [aws_config_configuration_recorder_status.main]

  # INTENTIONAL: Long evaluation period
  # MaximumExecutionFrequency = "TwentyFour_Hours" # Should be "One_Hour"
}

# Rule 2: Detect public S3 buckets
resource "aws_config_config_rule" "s3_public_read" {
  name = "${var.project_name}-s3-public-read-prohibited"

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_PUBLIC_READ_PROHIBITED"
  }

  # COST SAVING: Config recorder disabled, so rules won't work but that's OK for cost savings
  # depends_on = [aws_config_configuration_recorder_status.main]
}

# Rule 3: Detect IAM policies with full access
resource "aws_config_config_rule" "iam_no_full_access" {
  name = "${var.project_name}-iam-no-full-access"

  source {
    owner             = "AWS"
    source_identifier = "IAM_USER_NO_POLICIES_CHECK"
  }

  # COST SAVING: Config recorder disabled, so rules won't work but that's OK for cost savings
  # depends_on = [aws_config_configuration_recorder_status.main]
}

# Rule 4: Detect EC2 IMDSv1
resource "aws_config_config_rule" "ec2_imdsv2" {
  name = "${var.project_name}-ec2-imdsv2-check"

  source {
    owner             = "AWS"
    source_identifier = "EC2_IMDSV2_CHECK"
  }

  # COST SAVING: Config recorder disabled, so rules won't work but that's OK for cost savings
  # depends_on = [aws_config_configuration_recorder_status.main]
}

# IAM Role for Config
resource "aws_iam_role" "config" {
  name = "${var.project_name}-config-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "config" {
  role       = aws_iam_role.config.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

# GuardDuty - Threat Detection
# NOTE: GuardDuty requires a subscription/trial activation in AWS Console first for Free Tier accounts
# If you get "SubscriptionRequiredException":
#   1. Go to AWS Console → GuardDuty → Enable GuardDuty (30-day free trial)
#   2. Or skip this resource by commenting it out
# For Free Tier: GuardDuty has a 30-day free trial, then charges apply
resource "aws_guardduty_detector" "main" {
  count                        = var.enable_guardduty ? 1 : 0 # Make it optional
  enable                       = true
  finding_publishing_frequency = "FIFTEEN_MINUTES" # INTENTIONAL: Should be "ONE_HOUR" or "SIX_HOURS"

  # INTENTIONAL: S3 protection disabled
  # datasources {
  #   s3 {
  #     enable = true
  #   }
  # }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-guardduty"
    }
  )

  lifecycle {
    ignore_changes = [enable]
    # If subscription not enabled, terraform will fail but resource won't be destroyed on next apply
  }
}

# GuardDuty S3 Protection (if enabled)
# resource "aws_guardduty_detector_feature" "s3" {
#   detector_id = aws_guardduty_detector.main.id
#   name        = "S3_DATA_EVENTS"
#   status      = "ENABLED"
# }

# EventBridge Rule for GuardDuty Findings
# Only create if GuardDuty is enabled
resource "aws_cloudwatch_event_rule" "guardduty_findings" {
  count       = var.enable_guardduty ? 1 : 0
  name        = "${var.project_name}-guardduty-findings"
  description = "Capture GuardDuty findings"

  event_pattern = jsonencode({
    source      = ["aws.guardduty"]
    detail-type = ["GuardDuty Finding"]
  })

  tags = var.tags
}

# EventBridge Target (SNS topic for notifications)
# INTENTIONAL: No SNS topic configured
# resource "aws_cloudwatch_event_target" "guardduty_sns" {
#   rule      = aws_cloudwatch_event_rule.guardduty_findings.name
#   target_id = "SendToSNS"
#   arn       = aws_sns_topic.security_alerts.arn
# }

# Security Hub - Centralized Findings
# NOTE: Security Hub requires a subscription/trial activation in AWS Console first for Free Tier accounts
# If you get "SubscriptionRequiredException":
#   1. Go to AWS Console → Security Hub → Enable Security Hub (30-day free trial)
#   2. Or skip this resource by commenting it out
# For Free Tier: Security Hub has a 30-day free trial, then charges apply
resource "aws_securityhub_account" "main" {
  count                    = var.enable_security_hub ? 1 : 0 # Make it optional
  enable_default_standards = true

  # INTENTIONAL: No custom insights configured

  lifecycle {
    ignore_changes = [enable_default_standards]
    # If subscription not enabled, terraform will fail but resource won't be destroyed on next apply
  }
}

# Security Hub Standards Subscription
# These are enabled by default when enable_default_standards = true
# - CIS AWS Foundations Benchmark
# - AWS Foundational Security Best Practices

# Preventative Control Example: SCP (Service Control Policy)
# This would be at the Organization level, but we'll document it
# resource "aws_organizations_policy" "prevent_public_s3" {
#   name        = "PreventPublicS3"
#   description = "Prevent creation of public S3 buckets"
#   type        = "SERVICE_CONTROL_POLICY"
#   content     = <<POLICY
# {
#   "Version": "2012-10-17",
#   "Statement": [
#     {
#       "Effect": "Deny",
#       "Action": [
#         "s3:PutBucketPublicAccessBlock"
#       ],
#       "Resource": "*",
#       "Condition": {
#         "StringNotEquals": {
#           "s3:PublicAccessBlockConfiguration": {
#             "BlockPublicAcls": "true",
#             "BlockPublicPolicy": "true",
#             "IgnorePublicAcls": "true",
#             "RestrictPublicBuckets": "true"
#           }
#         }
#       }
#     }
#   ]
# }
# POLICY
# }

