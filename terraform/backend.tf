terraform {
  backend "s3" {
    bucket         = "infra-as-code-pipeline-tfstate-273354663959-ap-south-1"
    key            = "infra-as-code-pipeline/terraform.tfstate"
    region         = "ap-south-1"
    encrypt        = true
    dynamodb_table = "infra-as-code-pipeline-tf-locks"
  }
}
