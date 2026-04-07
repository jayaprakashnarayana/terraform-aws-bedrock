data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

# Role for Bedrock to assume during model customization (training)
resource "aws_iam_role" "bedrock_custom_model" {
  name = "${var.project_name}-bedrock-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "bedrock.amazonaws.com"
        }
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
          ArnEquals = {
            "aws:SourceArn" = "arn:${data.aws_partition.current.partition}:bedrock:${var.aws_region}:${data.aws_caller_identity.current.account_id}:model-customization-job/*"
          }
        }
      }
    ]
  })
}

resource "aws_iam_policy" "bedrock_s3_access" {
  name        = "${var.project_name}-bedrock-s3-access"
  description = "Allow Bedrock model customization to access S3 training data and write outputs"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.training_data.arn,
          "${aws_s3_bucket.training_data.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject"
        ]
        Resource = [
          aws_s3_bucket.model_output.arn,
          "${aws_s3_bucket.model_output.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "bedrock_s3_attach" {
  role       = aws_iam_role.bedrock_custom_model.name
  policy_arn = aws_iam_policy.bedrock_s3_access.arn
}

# (Optional) Log to CloudWatch during training
resource "aws_iam_policy" "bedrock_cloudwatch_access" {
  name        = "${var.project_name}-bedrock-cw-access"
  description = "Allow Bedrock model customization to write logs"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:${data.aws_partition.current.partition}:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/bedrock/model-customization/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "bedrock_cw_attach" {
  role       = aws_iam_role.bedrock_custom_model.name
  policy_arn = aws_iam_policy.bedrock_cloudwatch_access.arn
}

# Client role for invoking the provisioned model
resource "aws_iam_role" "client_invoke_role" {
  name = "${var.project_name}-invoke-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          # Define trusting entities (like an EC2 role, Lambda role, or specific user)
          # For generic setup, allowing the current account root to map users to this role
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
      }
    ]
  })
}

resource "aws_iam_policy" "client_invoke_policy" {
  name        = "${var.project_name}-invoke-policy"
  description = "Allows invoking the deployed Bedrock provisioned model"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ],
        Resource = [
          var.create_provisioned_model ? aws_bedrock_provisioned_model_throughput.this[0].provisioned_model_arn : "arn:${data.aws_partition.current.partition}:bedrock:${var.aws_region}:${data.aws_caller_identity.current.account_id}:provisioned-model/*"
        ]
      },
      {
        Effect = "Allow",
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey*"
        ],
        Resource = [
          aws_kms_key.bedrock_key.arn
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "client_invoke_attach" {
  role       = aws_iam_role.client_invoke_role.name
  policy_arn = aws_iam_policy.client_invoke_policy.arn
}
