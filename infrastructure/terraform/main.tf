data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "artifacts" {
  bucket = "${var.app_name}-artifacts-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_iam_role" "ec2_role" {
  name = "${var.app_name}-eb-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "web_tier" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWebTier"
}

resource "aws_iam_role_policy_attachment" "worker_tier" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWorkerTier"
}

resource "aws_iam_instance_profile" "ec2" {
  name = "${var.app_name}-eb-instance-profile"
  role = aws_iam_role.ec2_role.name
}

resource "aws_iam_role" "service_role" {
  name = "${var.app_name}-eb-service-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "elasticbeanstalk.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "service_health" {
  role       = aws_iam_role.service_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSElasticBeanstalkEnhancedHealth"
}

resource "aws_iam_role_policy_attachment" "managed_updates" {
  role       = aws_iam_role.service_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkManagedUpdatesCustomerRolePolicy"
}

resource "aws_elastic_beanstalk_application" "app" {
  name        = var.app_name
  description = "Production-style blue-green Node.js application"
}

module "blue" {
  source                = "./modules/elastic-beanstalk-environment"
  application_name      = aws_elastic_beanstalk_application.app.name
  environment_name      = "${var.app_name}-blue"
  role                  = "blue"
  solution_stack_name   = var.solution_stack_name
  instance_type         = var.instance_type
  instance_profile_name = aws_iam_instance_profile.ec2.name
  service_role_name     = aws_iam_role.service_role.name
  app_version           = var.blue_version
}

module "green" {
  source                = "./modules/elastic-beanstalk-environment"
  application_name      = aws_elastic_beanstalk_application.app.name
  environment_name      = "${var.app_name}-green"
  role                  = "green"
  solution_stack_name   = var.solution_stack_name
  instance_type         = var.instance_type
  instance_profile_name = aws_iam_instance_profile.ec2.name
  service_role_name     = aws_iam_role.service_role.name
  app_version           = var.blue_version
}
