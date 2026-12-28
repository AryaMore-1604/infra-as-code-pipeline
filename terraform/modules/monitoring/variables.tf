variable "project_name" {
  description = "Project name used for log group naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "production"], var.environment)
    error_message = "Environment must be dev, staging, or production."
  }
}

variable "retention_in_days" {
  description = "Number of days CloudWatch retains application logs"
  type        = number
  default     = 30
}
