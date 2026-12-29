variable "aws_region" {
  description = "AWS region for Terraform state resources."
  type        = string
  default     = "ap-south-1"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform state."
  type        = string
  default     = "infra-as-code-pipeline-tfstate-273354663959-ap-south-1"
}

variable "lock_table_name" {
  description = "DynamoDB table used for Terraform state locking."
  type        = string
  default     = "infra-as-code-pipeline-tf-locks"
}
