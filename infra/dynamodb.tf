# --------------------------
# DynamoDB (trips)
#
# --------------------------
resource "aws_dynamodb_table" "trips" {
  name         = "${local.name_prefix}-trips"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "car_id"
  range_key    = "trip_id"

  attribute { 
    name = "car_id"
    type = "S" 
}
  attribute { 
    name = "trip_id"
    type = "S" 
}

  attribute {
    name = "start_ts"
    type = "S" 
}

  global_secondary_index {
    name            = "by_car_time"
    hash_key        = "car_id"
    range_key       = "start_ts"
    projection_type = "ALL"
  }

  point_in_time_recovery { enabled = true }
  server_side_encryption { enabled = true }

}

