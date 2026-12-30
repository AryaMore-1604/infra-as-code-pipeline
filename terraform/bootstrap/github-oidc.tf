data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

resource "aws_iam_openid_connect_provider" "github_actions" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  tags = {
    Name      = "github-actions-oidc"
    Project   = "infra-as-code-pipeline"
    ManagedBy = "Terraform"
  }
}

data "aws_iam_policy_document" "github_actions_trust" {
  statement {
    sid     = "GitHubActionsFederatedTrust"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github_actions.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:AryaMore-1604/infra-as-code-pipeline:environment:staging",
        "repo:AryaMore-1604/infra-as-code-pipeline:environment:production"
      ]
    }
  }
}

resource "aws_iam_role" "github_actions" {
  name                 = "infra-as-code-pipeline-github-actions"
  description          = "GitHub Actions OIDC role for scoped ECR publishing and ECS deployments."
  assume_role_policy   = data.aws_iam_policy_document.github_actions_trust.json
  max_session_duration = 3600

  tags = {
    Project   = "infra-as-code-pipeline"
    ManagedBy = "Terraform"
  }
}

data "aws_iam_policy_document" "github_actions_deploy" {
  statement {
    sid       = "ECRAuthentication"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid       = "PublishProjectImages"
    effect    = "Allow"
    actions   = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages",
      "ecr:DescribeRepositories",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart"
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/infra-as-code-pipeline-*"
    ]
  }

  statement {
    sid       = "DescribeProjectClusters"
    effect    = "Allow"
    actions   = ["ecs:DescribeClusters"]
    resources = ["arn:${data.aws_partition.current.partition}:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:cluster/infra-as-code-pipeline-*"]
  }

  statement {
    sid       = "ManageProjectServices"
    effect    = "Allow"
    actions   = [
      "ecs:DescribeServices",
      "ecs:UpdateService"
    ]
    resources = ["arn:${data.aws_partition.current.partition}:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:service/infra-as-code-pipeline-*/infra-as-code-pipeline-*"]
  }

  statement {
    sid       = "ReadProjectTaskDefinitions"
    effect    = "Allow"
    actions   = ["ecs:DescribeTaskDefinition"]
    resources = ["arn:${data.aws_partition.current.partition}:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:task-definition/infra-as-code-pipeline-*:*"]
  }

  statement {
    sid       = "RegisterAndListTaskDefinitions"
    effect    = "Allow"
    actions   = ["ecs:ListTaskDefinitions", "ecs:RegisterTaskDefinition"]
    resources = ["*"]
  }

  statement {
    sid       = "ReadLoadBalancerHealthEndpoint"
    effect    = "Allow"
    actions   = ["elasticloadbalancing:DescribeLoadBalancers", "elasticloadbalancing:DescribeTargetGroups"]
    resources = ["*"]
  }

  statement {
    sid       = "PassOnlyProjectTaskRoles"
    effect    = "Allow"
    actions   = ["iam:PassRole"]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/infra-as-code-pipeline-*-ecs-execution-role",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/infra-as-code-pipeline-*-ecs-task-role"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "github_actions_deploy" {
  name   = "infra-as-code-pipeline-github-deploy"
  role   = aws_iam_role.github_actions.id
  policy = data.aws_iam_policy_document.github_actions_deploy.json
}

output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN."
  value       = aws_iam_openid_connect_provider.github_actions.arn
}

output "github_actions_role_arn" {
  description = "IAM role ARN assumed by the GitHub Actions deployment workflow."
  value       = aws_iam_role.github_actions.arn
}
