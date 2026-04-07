output "training_data_bucket_name" {
  description = "Name of the S3 bucket where you should upload the JSONL training data"
  value       = aws_s3_bucket.training_data.id
}

output "output_data_bucket_name" {
  description = "Name of the S3 bucket where the custom model training artifacts will be stored"
  value       = aws_s3_bucket.model_output.id
}

output "custom_model_arn" {
  description = "The ARN of the trained custom model"
  value       = aws_bedrock_custom_model.this.custom_model_arn
}

output "provisioned_model_arn" {
  description = "The ARN of the provisioned model throughput (for invoking)"
  value       = var.create_provisioned_model ? aws_bedrock_provisioned_model_throughput.this[0].provisioned_model_arn : null
}

output "bedrock_access_role_arn" {
  description = "The IAM role ARN clients should assume to invoke the provisioned model"
  value       = aws_iam_role.client_invoke_role.arn
}

output "vpc_id" {
  description = "The ID of the VPC created for Bedrock inference"
  value       = aws_vpc.bedrock_vpc.id
}

output "subnet_id" {
  description = "The ID of the private subnet created for Bedrock endpoints"
  value       = aws_subnet.bedrock_subnet.id
}
