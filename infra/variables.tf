variable "region" {
  type        = string
  description = "AWS region"
  default     = "us-west-2"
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

variable "lambda_zip_path" {
  type        = string
  description = "Path to the built Lambda zip (e.g., ./lambda/ingest.zip)"
  default     = "../lambda/ingest.zip"
}

variable "lambda_runtime" {
  type        = string
  description = "Lambda runtime"
  default     = "python3.12"
}

variable "lambda_handler" {
  type        = string
  description = "Lambda handler (module.function)"
  default     = "app.lambda_handler"
}

variable "cors_allow_origins" {
  type        = list(string)
  description = "CORS allowed origins for the HTTP API"
  default     = ["*"]
}