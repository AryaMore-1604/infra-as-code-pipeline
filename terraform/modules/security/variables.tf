variable "project_name" {
  description = "Project name used for security group names and tags"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where security groups will be created"
  type        = string
}

variable "container_port" {
  description = "Application container port"
  type        = number
  default     = 8000
}

variable "environment" {
  description = "Deployment environment used for unique IAM role names"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "production"], var.environment)
    error_message = "Environment must be dev, staging, or production."
  }
}
