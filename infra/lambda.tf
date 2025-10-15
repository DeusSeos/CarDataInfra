resource "aws_lambda_function" "ingest" {
  function_name = "${local.name_prefix}-ingest"
  role          = aws_iam_role.lambda.arn
  runtime       = var.lambda_runtime
  handler       = var.lambda_handler
  filename      = var.lambda_zip_path
  source_code_hash = filebase64sha256(var.lambda_zip_path)
  timeout       = 10
  memory_size   = 256
  environment {
    variables = {
      TRIPS_TABLE     = aws_dynamodb_table.trips.name
      RAW_BUCKET_NAME = aws_s3_bucket.raw.bucket
    }
  }
}