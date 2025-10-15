terraform {
  backend "s3" {
    bucket = "cardata-dev-terraform-state"
    key    = "terraform.tfstate"
    region = "us-west-2"
    workspace_key_prefix = "cardata"
    use_lockfile = true
  }
}