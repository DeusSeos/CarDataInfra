# Trust policy
data "aws_iam_policy_document" "lambda_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals { 
        type = "Service"
        identifiers = ["lambda.amazonaws.com"] 
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${local.name_prefix}-ingest-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

# Permissions for Lambda
data "aws_iam_policy_document" "lambda_policy" {
  statement {
    sid     = "DynamoDBTripsRW"
    effect  = "Allow"
    actions = ["dynamodb:PutItem","dynamodb:UpdateItem","dynamodb:GetItem"]
    resources = [aws_dynamodb_table.trips.arn]
  }

  statement {
    sid     = "S3RawWrite"
    effect  = "Allow"
    actions = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.raw.arn}/*"]
  }

  statement {
    sid     = "Logs"
    effect  = "Allow"
    actions = ["logs:CreateLogGroup","logs:CreateLogStream","logs:PutLogEvents"]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "lambda_inline" {
  name   = "${local.name_prefix}-ingest-lambda-policy"
  policy = data.aws_iam_policy_document.lambda_policy.json
}

resource "aws_iam_role_policy_attachment" "lambda_attach" {
  role       = aws_iam_role.lambda.name
  policy_arn = aws_iam_policy.lambda_inline.arn
}


# Allow API Gateway v2 (HTTP API) to invoke the Lambda
resource "aws_lambda_permission" "apigw_invoke" {
  statement_id  = "AllowInvokeFromHttpApi"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingest.arn
  principal  = "apigateway.amazonaws.com"
  source_arn = "${aws_apigatewayv2_api.ingest.execution_arn}/*/*/*"
}