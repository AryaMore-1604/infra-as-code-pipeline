#!/usr/bin/env bash
set -euo pipefail

# Print the one-time GitHub Environment setup instructions.
# GitHub Environment protection rules and variables are configured in
# repository settings; this script does not read or store credentials.

REPOSITORY="AryaMore-1604/infra-as-code-pipeline"
ROLE_ARN="${1:-}"

if [[ -z "$ROLE_ARN" ]]; then
  echo "Usage: $0 <github-actions-role-arn>"
  exit 2
fi

cat <<EOF
Configure these environments in https://github.com/$REPOSITORY/settings/environments

1. Create environment: staging
   Add environment variable:
     AWS_ROLE_ARN=$ROLE_ARN

2. Create environment: production
   Add environment variable:
     AWS_ROLE_ARN=$ROLE_ARN
   Enable required reviewers and prevent self-review if available.

The IAM OIDC trust policy accepts only:
  repo:$REPOSITORY:environment:staging
  repo:$REPOSITORY:environment:production
EOF
