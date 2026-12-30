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
```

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

## Terraform Remote State Backend

The project uses Amazon S3 for remote Terraform state storage and
Amazon DynamoDB for state locking.

### Backend Resources

| Resource | Configuration |
|---|---|
| S3 bucket | infra-as-code-pipeline-tfstate-273354663959-ap-south-1 |
| State key | infra-as-code-pipeline/terraform.tfstate |
| AWS region | ap-south-1 |
| Encryption | AES256 |
| Versioning | Enabled |
| DynamoDB table | infra-as-code-pipeline-tf-locks |
| Billing mode | PAY_PER_REQUEST |

The S3 bucket blocks public access. Versioning helps recover previous
versions of the Terraform state.

### Bootstrap Backend Resources

The bootstrap configuration is located in `terraform/bootstrap`.
It creates the S3 bucket and DynamoDB locking table.

Initialize and validate the bootstrap configuration:

    cd terraform/bootstrap
    terraform init -backend=false
    terraform fmt -check -recursive
    terraform validate

Review the proposed resources before applying:

    terraform plan
    terraform apply

The bootstrap state is maintained separately from the main Terraform
backend because it manages the backend resources themselves.

### Initialize the Main Backend

From the main Terraform directory:

    cd terraform
    terraform init -migrate-state

### Workspace Management

Create the environment workspaces:

    terraform workspace new dev
    terraform workspace new staging
    terraform workspace new production

List and select workspaces:

    terraform workspace list
    terraform workspace select dev

Each environment has an independent remote state file.

**Important:** Always review Terraform plans before applying changes
to AWS infrastructure.
