variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "app_name" {
  type    = string
  default = "blue-green-production-app"
}

variable "solution_stack_name" {
  type    = string
  default = "64bit Amazon Linux 2023 v6.12.7 running Node.js 22"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "blue_version" {
  type    = string
  default = "1.0.0"
}

variable "tags" {
  type = map(string)
  default = {
    Environment = "demo"
  }
}
