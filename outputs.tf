output "http_api_url" {
  value       = aws_apigatewayv2_api.ingest.api_endpoint
  description = "Base URL for the ingest HTTP API (POST /events)"
}

output "raw_bucket" {
  value       = aws_s3_bucket.raw.bucket
  description = "S3 bucket for raw ingest events"
}

output "athena_results_bucket" {
  value       = aws_s3_bucket.athena_results.bucket
  description = "S3 bucket for Athena query results"
}

output "dynamodb_trips_table" {
  value       = aws_dynamodb_table.trips.name
  description = "DynamoDB trips table"
}
