# Infrastructure as Code & CI/CD Pipeline

An AWS deployment platform for a containerized FastAPI service, provisioned with Terraform and delivered through GitHub Actions.

## Assignment coverage

- Reusable Terraform modules for VPC networking, ECS/Fargate compute, IAM/security groups, and CloudWatch monitoring.
- Separate `dev`, `staging`, and `production` Terraform workspaces with isolated remote state.
- S3 remote state with versioning, AES-256 encryption, public-access blocking, and DynamoDB state locking.
- GitHub Actions CI: Python lint/tests, Terraform formatting/validation/TFLint, and Docker build.
- Pull requests targeting `main` deploy the same-repository PR revision to staging after validation.
- Pushes to `main` deploy to production after the GitHub production environment approval gate.
- GitHub OIDC authentication; no long-lived AWS access keys in GitHub.
- Immutable ECR image tags, ECS Fargate deployment, ALB health checks, CloudWatch logs, and ECS autoscaling.
- Deployment health verification with a five-minute timeout and previous-task-definition rollback; ECS deployment circuit breaker is also enabled.

## Architecture

```mermaid
flowchart TD
  Dev[Developer] --> PR[Pull Request to main]
  PR --> CI[GitHub Actions validation]
  CI --> Tests[Lint, tests, Terraform validation, Docker build]
  Tests -->|same-repository PR| OIDC1[GitHub OIDC]
  OIDC1 --> ECR1[ECR staging image]
  ECR1 --> ECS1[ECS Fargate staging]
  ECS1 --> H1[ALB /health verification]
  H1 -->|healthy| Merge[Merge to main]
  Merge --> Approval[GitHub production environment approval]
  Approval --> OIDC2[GitHub OIDC]
  OIDC2 --> ECR2[ECR production image]
  ECR2 --> ECS2[ECS Fargate production]
  ECS2 --> H2[ALB /health verification]
  H2 -->|failed within 5 minutes| Rollback[Restore previous task definition]
  H2 -->|healthy| Live[Production application]
  TF[Terraform workspaces] --> VPC[VPC and subnets]
  TF --> ECS1
  TF --> ECS2
  TF --> Logs[CloudWatch log groups]
  State[S3 state + DynamoDB lock] --- TF
```

## Repository layout

```text
.github/workflows/
  ci.yml                 # Pull request and main-branch validation
  deploy.yml             # Staging and production ECS delivery
app/
  main.py                # FastAPI application and health endpoint
  tests/                 # API tests
  Dockerfile
terraform/
  bootstrap/             # S3/DynamoDB state backend and GitHub OIDC role
  modules/
    networking/
    compute/
    security/
    monitoring/
  environments/
  backend.tf
  main.tf
scripts/
  configure-github-environments.sh
```

## Pipeline flow

### Continuous integration

For pull requests and pushes to `main`, `.github/workflows/ci.yml` and the validation job in `.github/workflows/deploy.yml` run Python Ruff linting and pytest, Terraform formatting/validation/TFLint, and a Docker build. The deployment jobs depend on successful validation.

### Staging

A pull request targeting `main` deploys to staging only when the PR originates from this same repository. Fork pull requests never receive AWS credentials. The job uses the GitHub `staging` environment and an OIDC role.

### Production

A push to `main` deploys to production through the GitHub `production` environment. Configure required reviewers for this environment in repository settings so the job pauses for approval.

Both deploy jobs use the commit SHA as an immutable ECR tag, capture the currently deployed task definition, render a new task definition with the new image, and update the ECS service. They verify the ALB `/health` endpoint for up to five minutes. If the health check does not pass, the workflow attempts to restore the captured task definition. The ECS deployment circuit breaker with rollback is an additional safety net.

## AWS architecture and cost-conscious choices

- Region: `ap-south-1` (Mumbai).
- Each workspace provisions its own VPC, two public subnets, two private subnets, internet gateway, ECR repository, ECS cluster/service, ALB, security groups, IAM task roles, and CloudWatch log group.
- Fargate tasks run in public subnets with public IPs to avoid a NAT Gateway. ECS task ingress is restricted to the ALB security group on TCP/8000. This is a cost-conscious demonstration trade-off; a production system should prefer private task subnets with controlled egress.
- ECS service desired count starts at two and autoscaling is bounded from two to six tasks.
- CloudWatch application log retention is 30 days.
- ECR image tags are immutable and image scanning on push is enabled.

### Indicative monthly cost estimate

Planning estimate only; not a quote. Assumptions: all three workspaces run continuously, each has two 0.25-vCPU/0.5-GB Fargate tasks, one internet-facing ALB, modest traffic, low log/data-transfer volume, and no NAT Gateway.

| Cost driver | Planning estimate per month |
|---|---:|
| Fargate compute (six baseline tasks total) | US$55–80 |
| Three Application Load Balancers and light LCU usage | US$55–75 |
| Public IPv4 addresses, ECR storage, CloudWatch logs, S3/DynamoDB state, light data transfer | US$15–35 |
| **Indicative total** | **US$125–190/month** |

Actual charges depend on Mumbai-region rates, ALB LCU-hours, public IPv4 allocation, traffic, logs, data transfer, image storage, and autoscaling. Taxes are excluded. Check the current [AWS Pricing Calculator](https://calculator.aws/#/) before provisioning. For a low-cost demo, keep only the environment being tested running and destroy unused environment infrastructure after reviewing its destroy plan.

## Prerequisites

- AWS account with permission to bootstrap the Terraform backend and provision the listed infrastructure.
- AWS CLI v2, Terraform 1.15.9 or compatible, and Docker.
- GitHub repository admin access to configure environments.
- GitHub Actions enabled for this repository.

## One-time AWS bootstrap

The bootstrap Terraform configuration is separate from the main application state. It manages the S3 state bucket, DynamoDB lock table, GitHub OIDC provider, and scoped GitHub Actions IAM role.

From the repository root:

```bash
cd terraform/bootstrap
terraform init -backend=false
terraform fmt -check
terraform validate
terraform plan
```

Review the plan. It should preserve the existing S3 bucket and DynamoDB table and add the GitHub OIDC provider and IAM role. Apply only after confirming there are no unexpected replacements or deletions:

```bash
terraform apply
terraform output -raw github_actions_role_arn
```

The bootstrap state is local and must be backed up securely. Do not delete `terraform/bootstrap/terraform.tfstate`; it tracks the backend and OIDC resources.

## GitHub repository configuration

Create two GitHub Environments under **Settings → Environments**:

- `staging`
- `production`

For `production`, enable required reviewers and prevent self-review if available. Add an environment variable named `AWS_ROLE_ARN` to both environments, using the ARN returned by `terraform output -raw github_actions_role_arn`.

The IAM trust policy accepts only this repository's `staging` and `production` environment subjects. Do not add static AWS access keys.

A helper script prints the exact configuration values:

```bash
bash scripts/configure-github-environments.sh <github-actions-role-arn>
```

## Main Terraform deployment

The main Terraform backend is configured in `terraform/backend.tf`. Initialize it and select the environment you intend to provision:

```bash
cd terraform
terraform init -migrate-state
terraform workspace select staging || terraform workspace new staging
```

The ECS service's initial task definition references the immutable ECR tag `bootstrap`. Therefore, create the environment's ECR repository first, push the bootstrap image, and only then create the rest of the infrastructure:

```bash
terraform plan -target=module.compute.aws_ecr_repository.this
terraform apply -target=module.compute.aws_ecr_repository.this

aws ecr get-login-password --region ap-south-1 | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.ap-south-1.amazonaws.com
docker build -t infra-as-code-pipeline-staging:bootstrap ../app
docker tag infra-as-code-pipeline-staging:bootstrap <ACCOUNT_ID>.dkr.ecr.ap-south-1.amazonaws.com/infra-as-code-pipeline-staging:bootstrap
docker push <ACCOUNT_ID>.dkr.ecr.ap-south-1.amazonaws.com/infra-as-code-pipeline-staging:bootstrap

terraform plan
terraform apply
```

Replace `<ACCOUNT_ID>` with the AWS account ID. Repeat for `dev` and `production` only if those environments are required. Select each workspace explicitly and review its plan before applying. The staging and production ECS cluster/service names are `infra-as-code-pipeline-staging` and `infra-as-code-pipeline-production`.

## Runbook

### Check application and service health

```bash
aws ecs describe-services --cluster infra-as-code-pipeline-staging --services infra-as-code-pipeline-staging --region ap-south-1
aws ecs describe-services --cluster infra-as-code-pipeline-production --services infra-as-code-pipeline-production --region ap-south-1
aws logs tail /ecs/infra-as-code-pipeline-staging --follow --region ap-south-1
```

Use the ALB DNS name from Terraform output and open `/health`. A healthy response is JSON with `{"status":"healthy"}`.

### Roll back a deployment manually

Find the previous task definition revision in ECS task definitions, then run:

```bash
aws ecs update-service \
  --cluster infra-as-code-pipeline-production \
  --service infra-as-code-pipeline-production \
  --task-definition infra-as-code-pipeline-production:<PREVIOUS_REVISION> \
  --region ap-south-1

aws ecs wait services-stable \
  --cluster infra-as-code-pipeline-production \
  --services infra-as-code-pipeline-production \
  --region ap-south-1
```

Replace `<PREVIOUS_REVISION>` with a verified revision. Confirm the ALB `/health` endpoint and CloudWatch logs after rollback.

### Investigate a failed deployment

1. Open the failed run in the GitHub Actions tab.
2. Inspect ECS service events and deployment state.
3. Inspect the environment's CloudWatch log group.
4. Confirm the target group has healthy targets.
5. If automatic rollback did not complete, use the manual rollback procedure above.

### Tear down an environment

Select the exact workspace, inspect the destroy plan, and only then destroy resources:

```bash
cd terraform
terraform workspace select dev
terraform plan -destroy
terraform destroy
```

Repeat only for environments that should be removed. Do not destroy the backend bucket/table while any workspace still depends on them. Preserve the bootstrap state until backend resources are intentionally retired.

## Security notes

- No AWS access keys, passwords, or credentials are committed.
- GitHub OIDC trust is restricted to this repository's named deployment environments.
- Fork PRs cannot assume the AWS role.
- IAM permissions are limited to project ECR repositories, ECS deployment operations, ELB read-only discovery, and passing only project ECS task roles.
- ECS task ingress is limited to the ALB security group.
- Review all Terraform plans before applying or destroying infrastructure.

## Submission checklist

- [ ] CI workflow passes on the final commit.
- [ ] Bootstrap backend and OIDC role are applied and verified.
- [ ] GitHub staging and production environments are configured.
- [ ] Terraform infrastructure is applied to the required workspaces.
- [ ] A same-repository PR successfully deploys to staging.
- [ ] A main-branch deployment successfully deploys to production after approval.
- [ ] Rollback is intentionally tested and documented with evidence.
- [ ] AWS cost estimate is reviewed against the Pricing Calculator.

## License

Educational capstone project.
