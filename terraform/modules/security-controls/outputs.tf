output "cloudtrail_arn" {
  description = "ARN of the CloudTrail"
  value       = aws_cloudtrail.main.arn
}

output "cloudtrail_id" {
  description = "ID of the CloudTrail"
  value       = aws_cloudtrail.main.id
}

# COST SAVING: Config recorder disabled
# output "config_recorder_name" {
#   description = "Name of the Config recorder"
#   value       = aws_config_configuration_recorder.main.name
# }

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector (null if not enabled)"
  value       = try(aws_guardduty_detector.main[0].id, null)
}

output "security_hub_arn" {
  description = "ARN of the Security Hub (null if not enabled)"
  value       = try(aws_securityhub_account.main[0].arn, null)
}

