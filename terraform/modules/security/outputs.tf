output "alb_security_group_id" {
  description = "Security group ID for the Application Load Balancer"
  value       = aws_security_group.alb.id
}

output "ecs_security_group_id" {
  description = "Security group ID for ECS tasks"
  value       = aws_security_group.ecs.id
}

output "ecs_execution_role_arn" {
  description = "IAM role ARN used by ECS to pull images and publish logs"
  value       = aws_iam_role.ecs_execution.arn
}

output "ecs_task_role_arn" {
  description = "IAM role ARN assigned to the application containers"
  value       = aws_iam_role.ecs_task.arn
}
