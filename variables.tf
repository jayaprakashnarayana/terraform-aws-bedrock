variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "A prefix for naming resources"
  type        = string
  default     = "titan-custom-model"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "base_model_identifier" {
  description = "The ARN of the foundational model to customize (e.g., arn:aws:bedrock:us-east-1::foundation-model/amazon.titan-text-lite-v1)"
  type        = string
  default     = "arn:aws:bedrock:us-east-1::foundation-model/amazon.titan-text-lite-v1"
}

variable "training_data_s3_uri" {
  description = "The S3 URI to the JSONL training dataset (e.g., s3://my-bucket/training-data.jsonl). If not provided, the module will create an empty bucket and you must manually upload the data and update this variable later."
  type        = string
  default     = ""
}

variable "hyperparameters" {
  description = "Hyperparameters for the Bedrock custom model training job"
  type        = map(string)
  default = {
    "epochCount"              = "1"
    "batchSize"               = "1"
    "learningRate"            = "0.00001"
    "learningRateWarmupSteps" = "0"
  }
}

variable "create_provisioned_model" {
  description = "Whether to create a provisioned throughput model (Warning: This incurs significant hourly costs)"
  type        = bool
  default     = false
}

variable "provisioned_model_commitment_duration" {
  description = "Commitment duration for provisioned runtime (e.g., OneMonth, SixMonths). Required if create_provisioned_model is true."
  type        = string
  default     = "OneMonth"
}

variable "custom_model_tags" {
  description = "Tags to apply to the custom model"
  type        = map(string)
  default     = {}
}
