data "aws_availability_zones" "available" {
  state = "available"
}

# VPC configuration for secure inference
resource "aws_vpc" "bedrock_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_flow_log" "vpc_flow_log" {
  log_destination      = aws_s3_bucket.logging_bucket.arn
  log_destination_type = "s3"
  traffic_type         = "ALL"
  vpc_id               = aws_vpc.bedrock_vpc.id
}

resource "aws_subnet" "bedrock_subnet" {
  vpc_id                  = aws_vpc.bedrock_vpc.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 4, 0)
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project_name}-subnet-private"
  }
}

resource "aws_security_group" "bedrock_vpc_endpoints_sg" {
  name        = "${var.project_name}-vpc-endpoints-sg"
  description = "Security group for Bedrock VPC endpoints"
  vpc_id      = aws_vpc.bedrock_vpc.id

  # Allow inbound HTTPS from within the VPC for Bedrock inference
  ingress {
    description = "Allow inbound HTTPS from within the VPC for Bedrock inference"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Allow all outbound traffic internally to the VPC only"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = {
    Name = "${var.project_name}-sg"
  }
}

# VPC Endpoint for Bedrock Runtime (Required to invoke models securely inside the VPC)
resource "aws_vpc_endpoint" "bedrock_runtime" {
  vpc_id            = aws_vpc.bedrock_vpc.id
  service_name      = "com.amazonaws.${var.aws_region}.bedrock-runtime"
  vpc_endpoint_type = "Interface"

  security_group_ids  = [aws_security_group.bedrock_vpc_endpoints_sg.id]
  subnet_ids          = [aws_subnet.bedrock_subnet.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.project_name}-bedrock-runtime-vpce"
  }
}

# VPC Endpoint for S3 (Gateway endpoint to access S3 internally if necessary)
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.bedrock_vpc.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"

  tags = {
    Name = "${var.project_name}-s3-vpce"
  }
}
