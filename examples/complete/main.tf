provider "aws" {
  region = "us-east-1"
}

module "test_bedrock_deployment" {
  source = "../../"

  project_name = "demo-titan"
  aws_region   = "us-east-1"

  # Using Titan Text Lite as the base model
  base_model_identifier = "arn:aws:bedrock:us-east-1::foundation-model/amazon.titan-text-lite-v1"

  # VPC settings
  vpc_cidr = "10.10.0.0/16"

  # Warning: Keep this false for testing unless you want to incur provisioned throughput costs
  create_provisioned_model = false

  hyperparameters = {
    "epochCount"              = "1"
    "batchSize"               = "1"
    "learningRate"            = "0.00001"
    "learningRateWarmupSteps" = "0"
  }
}

output "module_training_bucket" {
  value = module.test_bedrock_deployment.training_data_bucket_name
}

output "module_invoke_role" {
  value = module.test_bedrock_deployment.bedrock_access_role_arn
}
