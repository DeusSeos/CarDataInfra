variable "region" {
  type        = string
  description = "AWS region"
  default     = "us-west-2"
}

variable "state_bucket_name" {
  type        = string
  description = "S3 bucket name to store Terraform remote state"
  default = "${var.project}-${var.environment}-tf-state"
}

variable "lock_table_name" {
  type        = string
  description = "DynamoDB table name for Terraform state locking"
  default     = "terraform-state-lock"
}


variable "project" {
  type        = string
  description = "Project slug (e.g., cardata)"
  default     = "cardata"
}

variable "environment" {
  type        = string
  description = "Environment (e.g., dev, prod)"
  default     = "dev"
}