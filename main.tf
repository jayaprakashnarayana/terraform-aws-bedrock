resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# The S3 bucket for training and validation data
resource "aws_s3_bucket" "training_data" {
  bucket = "${var.project_name}-training-${random_id.bucket_suffix.hex}"
}

# S3 Bucket for the custom model output (metrics, logs, artifact metadata)
resource "aws_s3_bucket" "model_output" {
  bucket = "${var.project_name}-output-${random_id.bucket_suffix.hex}"
}

# Creating an AWS Bedrock Custom Model (Fine-tuning a base model)
resource "aws_bedrock_custom_model" "this" {
  custom_model_name     = "${var.project_name}-model"
  job_name              = "${var.project_name}-job-${random_id.bucket_suffix.hex}"
  base_model_identifier = var.base_model_identifier
  role_arn              = aws_iam_role.bedrock_custom_model.arn

  # Hyperparameters defined for fine-tuning
  hyperparameters = var.hyperparameters

  output_data_config {
    s3_uri = "s3://${aws_s3_bucket.model_output.id}/custom-model-output/"
  }

  training_data_config {
    # If the user doesn't provide training data URI, point it to the empty training bucket.
    # Note: training WILL fail if there is no JSONL in this path, so it must be uploaded.
    s3_uri = var.training_data_s3_uri != "" ? var.training_data_s3_uri : "s3://${aws_s3_bucket.training_data.id}/train.jsonl"
  }

  custom_model_kms_key_id = null

  tags = var.custom_model_tags

  # Ensures IAM policies and buckets exist before trying to create the custom model job
  depends_on = [
    aws_iam_role_policy_attachment.bedrock_s3_attach,
    aws_iam_role_policy_attachment.bedrock_cw_attach
  ]
}

# Deploying the Custom Model to a Provisioned Throughput (Hosted Endpoint)
# WARNING: This acts as the actual "running in AWS" part but incurs significant costs.
resource "aws_bedrock_provisioned_model_throughput" "this" {
  # Conditional creation flag
  count = var.create_provisioned_model ? 1 : 0

  provisioned_model_name = "${var.project_name}-provisioned"
  model_arn              = aws_bedrock_custom_model.this.custom_model_arn
  commitment_duration    = var.provisioned_model_commitment_duration
  model_units            = var.provisioned_model_units
  tags                   = var.custom_model_tags

  # Provisioning takes time and relies on the model being successfully customized
  depends_on = [
    aws_bedrock_custom_model.this
  ]
}
