output "bucket_id" {
  description = "ID of the S3 bucket"
  value       = aws_s3_bucket.backups.id
}

output "bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.backups.arn
}

output "bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.backups.id
}

output "bucket_domain_name" {
  description = "Domain name of the S3 bucket"
  value       = aws_s3_bucket.backups.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "Regional domain name of the S3 bucket"
  value       = aws_s3_bucket.backups.bucket_regional_domain_name
}

output "public_url" {
  description = "Public URL to access the bucket (INTENTIONAL: Public access)"
  value       = "https://${aws_s3_bucket.backups.id}.s3.amazonaws.com"
}

