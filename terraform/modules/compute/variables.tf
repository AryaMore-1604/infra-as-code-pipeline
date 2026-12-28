variable "project_name" {
  description = "Project name used for resource naming"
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

variable "vpc_id" {
  description = "VPC ID where the load balancer and target group will be created"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs used by the internet-facing load balancer"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group ID attached to the ALB"
  type        = string
}

variable "container_port" {
  description = "Port exposed by the application container"
  type        = number
  default     = 8000
}

variable "task_subnet_ids" {
  description = "Public subnet IDs used by ECS tasks in the cost-conscious deployment"
  type        = list(string)
}

variable "ecs_security_group_id" {
  description = "Security group ID attached to ECS tasks"
  type        = string
}

variable "ecs_execution_role_arn" {
  description = "IAM execution role ARN used by ECS"
  type        = string
}

variable "ecs_task_role_arn" {
  description = "IAM task role ARN assigned to containers"
  type        = string
}

variable "aws_region" {
  description = "AWS region used for CloudWatch logging"
  type        = string
}

variable "image_tag" {
  description = "ECR image tag used by the ECS task definition"
  type        = string
  default     = "bootstrap"
}

variable "log_group_name" {
  description = "CloudWatch log group used by the ECS application container"
  type        = string
}
