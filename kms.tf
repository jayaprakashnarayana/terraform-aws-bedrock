data "aws_caller_identity" "kms_current" {}
data "aws_partition" "kms_current" {}

resource "aws_kms_key" "bedrock_key" {
  description             = "KMS key used to encrypt Bedrock models, S3 training data, and outputs"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:${data.aws_partition.kms_current.partition}:iam::${data.aws_caller_identity.kms_current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow Bedrock to use the key"
        Effect = "Allow"
        Principal = {
          Service = "bedrock.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-bedrock-key"
  }
}

resource "aws_kms_alias" "bedrock_key_alias" {
  name          = "alias/${var.project_name}-bedrock-key"
  target_key_id = aws_kms_key.bedrock_key.key_id
}
