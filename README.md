# Infrastructure as Code & CI/CD Pipeline

## Project Overview

This project implements an automated AWS infrastructure and CI/CD
platform for an e-commerce application.

The objective is to replace manual production deployments with
repeatable Terraform infrastructure provisioning and GitHub Actions
automation.

## Technology Stack

- AWS VPC
- Amazon ECS with Fargate
- Application Load Balancer
- Amazon ECR
- AWS IAM
- Amazon CloudWatch
- Terraform
- GitHub Actions
- Docker
- Amazon S3 and DynamoDB for Terraform remote state

## Planned Architecture

```mermaid
flowchart TD
    A[Developer] --> B[GitHub Pull Request]
    B --> C[GitHub Actions]
    C --> D[Lint and Test]
    D --> E[Docker Build]
    E --> F[Amazon ECR]
    F --> G[Deploy to ECS Staging]
    G --> H[Manual Approval]
    H --> I[Deploy to ECS Production]
    I --> J[Application Load Balancer]
    J --> K[E-commerce Application]

## Terraform Workspace Configuration

The project uses Terraform workspaces to maintain separate state
for development, staging, and production environments.

| Workspace | VPC CIDR |
|---|---|
| dev | 10.10.0.0/16 |
| staging | 10.20.0.0/16 |
| production | 10.30.0.0/16 |

### Initialize Terraform

Run from the terraform directory:

    cd terraform
    terraform init

### Select an environment

Development:

    terraform workspace select dev

Staging:

    terraform workspace select staging

Production:

    terraform workspace select production

### Verify the active workspace

    terraform workspace list
    terraform workspace show

Each workspace maintains a separate Terraform state.
The selected workspace determines the environment-specific
network configuration.
