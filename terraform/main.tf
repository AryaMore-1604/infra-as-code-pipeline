locals {
  environment_config = {
    dev = {
      vpc_cidr = "10.10.0.0/16"
    }
    staging = {
      vpc_cidr = "10.20.0.0/16"
    }
    production = {
      vpc_cidr = "10.30.0.0/16"
    }
  }

  environment_name = contains(
    keys(local.environment_config),
    terraform.workspace
  ) ? terraform.workspace : "dev"

  selected_environment = local.environment_config[local.environment_name]

  subnet_prefix = split(".", local.selected_environment.vpc_cidr)[1]
}

module "networking" {
  source = "./modules/networking"

  project_name = var.project_name
  vpc_cidr     = local.selected_environment.vpc_cidr

  public_subnet_cidrs = [
    "10.${local.subnet_prefix}.1.0/24",
    "10.${local.subnet_prefix}.2.0/24"
  ]

  private_subnet_cidrs = [
    "10.${local.subnet_prefix}.11.0/24",
    "10.${local.subnet_prefix}.12.0/24"
  ]

  enable_nat_gateway = false
}

module "security" {
  source = "./modules/security"

  project_name   = var.project_name
  environment    = local.environment_name
  vpc_id         = module.networking.vpc_id
  container_port = 8000
}


module "compute" {
  source = "./modules/compute"

  project_name           = var.project_name
  environment            = local.environment_name
  vpc_id                 = module.networking.vpc_id
  public_subnet_ids      = module.networking.public_subnet_ids
  alb_security_group_id  = module.security.alb_security_group_id
  ecs_security_group_id  = module.security.ecs_security_group_id
  ecs_execution_role_arn = module.security.ecs_execution_role_arn
  ecs_task_role_arn      = module.security.ecs_task_role_arn
  task_subnet_ids        = module.networking.public_subnet_ids
  aws_region             = var.aws_region
  log_group_name         = module.monitoring.ecs_log_group_name
  container_port         = 8000
}

module "monitoring" {
  source = "./modules/monitoring"

  project_name = var.project_name
  environment  = local.environment_name
}
