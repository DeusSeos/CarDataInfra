# Glue role
data "aws_iam_policy_document" "glue_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["glue.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "glue" {
  name               = "${local.name_prefix}-glue-role"
  assume_role_policy = data.aws_iam_policy_document.glue_assume.json
}

data "aws_iam_policy_document" "glue_policy" {
  statement {
    sid     = "S3Read"
    effect  = "Allow"
    actions = ["s3:GetObject", "s3:ListBucket"]
    resources = [
      aws_s3_bucket.raw.arn,
      "${aws_s3_bucket.raw.arn}/*"
    ]
  }
  statement {
    sid    = "GlueCatalog"
    effect = "Allow"
    actions = [
      "glue:*Database*", "glue:*Table*", "glue:CreateCrawler", "glue:UpdateCrawler",
      "glue:StartCrawler", "glue:GetCrawler", "glue:GetTables", "glue:GetTable"
    ]
    resources = ["*"]
  }
  statement {
    sid       = "Logs"
    effect    = "Allow"
    actions   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "glue_inline" {
  name   = "${local.name_prefix}-glue-policy"
  policy = data.aws_iam_policy_document.glue_policy.json
}

resource "aws_iam_role_policy_attachment" "glue_attach" {
  role       = aws_iam_role.glue.name
  policy_arn = aws_iam_policy.glue_inline.arn
}

# Glue DB + Crawler over raw JSON
resource "aws_glue_catalog_database" "car_db" {
  name = replace("${local.name_prefix}_car_db", "-", "_")
}

resource "aws_glue_crawler" "raw_events" {
  name          = "${local.name_prefix}-raw-crawler"
  role          = aws_iam_role.glue.arn
  database_name = aws_glue_catalog_database.car_db.name

  s3_target { path = "s3://${aws_s3_bucket.raw.bucket}/raw/" }

  schema_change_policy {
    delete_behavior = "LOG"
    update_behavior = "UPDATE_IN_DATABASE"
  }

  configuration = jsonencode({
    Version       = 1.0
    Grouping      = { TableGroupingPolicy = "CombineCompatibleSchemas" }
    CrawlerOutput = { Partitions = { AddOrUpdateBehavior = "InheritFromTable" } }
  })
}

# Athena workgroup + results bucket
resource "aws_athena_workgroup" "wg" {
  name = "${local.name_prefix}_wg"
  configuration {
    enforce_workgroup_configuration = true
    result_configuration {
      output_location = "s3://${aws_s3_bucket.athena_results.bucket}/"
    }
  }
}
