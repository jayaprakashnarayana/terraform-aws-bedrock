# AWS Bedrock Terraform Module

This Terraform module automates the execution of deploying an advanced AWS Bedrock landscape, which allows you to:
1. Build a **Bedrock Custom Model** (fine-tune a foundation model).
2. Deploy the custom model as a **Provisioned Throughput** endpoint so you can run it inside AWS.
3. Establish a **secured VPC**, Private Subnets, and **Bedrock VPC Interface Endpoints** to ensure network calls don't traverse the public internet.
4. Auto-generate the **IAM least privilege** roles required for training the model and invoking it.

## Overview

AWS Bedrock handles models differently than traditional EC2/SageMaker deployments. Foundation models (like Titan or Claude) are accessed via serverless IAM-authenticated APIs. However, if you want your *own* fine-tuned model managed privately with guaranteed capacity, you:
1. Define a Custom Model (which kicks off a training job).
2. Purchase a Provisioned Throughput (which is the actual deployed infrastructure of the model).

## Cost Warning

> **WARNING**: Creating Provisioned Throughput in Amazon Bedrock is **extremely expensive** (typically thousands of dollars per month depending on the model and commitment).
> By default, `create_provisioned_model` is set to `false`, meaning this module will *only* spin up the VPC, S3 training buckets, and kick off the one-time custom model training job. If you intend to deploy the model fully, set `create_provisioned_model = true`.

## Prerequisite: Training Data

You must provide JSONL training data. The module will create an S3 Bucket for you (`training_data_bucket_name` in the module outputs). If you apply without setting `training_data_s3_uri`, the job might fail pending missing data.

## Usage Example

```hcl
module "bedrock_custom_model" {
  source = "./terraform-aws-bedrock"

  project_name          = "my-titan"
  aws_region            = "us-east-1"
  base_model_identifier = "arn:aws:bedrock:us-east-1::foundation-model/amazon.titan-text-lite-v1"
  
  # Set this to true to actually deploy the model for inference (be aware of costs)
  create_provisioned_model = false
}
```

## AWS Authentication

**Do not hardcode or commit your AWS Access Keys into these files.** Terraform automatically looks for your secure AWS credentials in your environment. 

Before running any Terraform commands, you must provide your AWS credentials using one of the following secure methods:

**Method 1: Environment Variables (Recommended for CI/CD or temporary sessions)**
```bash
export AWS_ACCESS_KEY_ID="your_access_key"
export AWS_SECRET_ACCESS_KEY="your_secret_key"
export AWS_SESSION_TOKEN="your_session_token" # (If using temporary credentials)
```

**Method 2: AWS CLI configuration (Recommended for Local Development)**
Run the following command and follow the prompts:
```bash
aws configure
```
This will securely store your credentials in `~/.aws/credentials` where Terraform will automatically find them.

## How to Run

To execute this module and build the resources in AWS, run the following commands sequentially from your terminal:

1. **Initialize Terraform:** This downloads the necessary AWS provider plugins.
   ```bash
   terraform init
   ```

2. **Validate the Configuration:** Ensure your syntax and variables are correct.
   ```bash
   terraform validate
   ```

3. **Preview Changes (Plan):** See exactly what resources Terraform will create in your AWS account before it actually does it.
   ```bash
   terraform plan
   ```

4. **Deploy Infrastructure (Apply):** Execute the plan to build the VPC, Buckets, Roles, and kick off the model training job.
   ```bash
   terraform apply
   ```
   *Type `yes` when prompted to confirm the deployment.*

5. **Tear Down (Destroy):** When you are done and want to delete all resources (to prevent ongoing costs).
   ```bash
   terraform destroy
   ```

## Inputs

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `base_model_identifier` | Foundation Model ARN to fine tune | `string` | `amazon.titan-text-lite-v1` |
| `create_provisioned_model` | Decides if inference deployment is made | `bool` | `false` |
| `hyperparameters` | Training tuning data | `map(string)` | ... |

## Outputs

| Name | Description |
|------|-------------|
| `custom_model_arn` | ARN of the model trained |
| `provisioned_model_arn` | ARN of the running model (if deployed) |
| `bedrock_access_role_arn` | The role you assume to run model predictions |
| `vpc_id` | The secure VPC created |

## Security Assessment (`tfsec`)

This module has been vigorously hardened according to AWS best practices. When scanning the raw `.tf` files with `tfsec`, the framework returns **0 vulnerabilities**:

```text
  results
  ──────────────────────────────────────────
  passed               37
  ignored              1
  critical             0
  high                 0
  medium               0
  low                  0

  No problems detected!
```

**Security Features Included:**
- S3 Buckets are strictly walled off from the public internet using `aws_s3_bucket_public_access_block`.
- All buckets and Bedrock resources encrypt data-at-rest using a Customer Managed `aws_kms_key`.
- All access to S3 resources is aggressively monitored via `aws_s3_bucket_logging`.
- VPC Networking enforces isolated `aws_flow_log` monitoring, and Security Groups strictly describe inbound and outbound limits.
