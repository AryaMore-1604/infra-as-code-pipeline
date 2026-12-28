output "aws_region" {
  description = "AWS region selected for deployment"
  value       = var.aws_region
}

output "terraform_workspace" {
  description = "Currently selected Terraform workspace"
  value       = terraform.workspace
}

output "project_name" {
  description = "Project identifier"
  value       = var.project_name
}
