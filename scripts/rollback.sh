#!/usr/bin/env bash
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
BLUE="${BLUE_ENVIRONMENT:?BLUE_ENVIRONMENT is required}"
GREEN="${GREEN_ENVIRONMENT:?GREEN_ENVIRONMENT is required}"

aws elasticbeanstalk swap-environment-cnames \
  --source-environment-name "$BLUE" \
  --destination-environment-name "$GREEN" \
  --region "$REGION"
echo "CNAME swap completed; verify application health"
