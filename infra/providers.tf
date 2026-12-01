# Provider và phiên bản Terraform
# Tác giả: Nguyễn Hồng Nhung
# Tuần thực hiện: 1

terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project = var.project
      owner   = var.owner
    }
  }
}
