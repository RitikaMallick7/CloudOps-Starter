terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote state so multiple engineers / CI can safely share this.
  # Bucket and table must exist before running `terraform init`
  # (see README for a one-time bootstrap command).
  backend "s3" {
    bucket         = "cloudops-starter-tfstate"
    key            = "cloudops-starter/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "cloudops-starter-tf-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
}
