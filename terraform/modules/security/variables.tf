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
