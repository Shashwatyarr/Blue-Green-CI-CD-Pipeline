#!/usr/bin/env bash
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
APPLICATION="${EB_APPLICATION_NAME:?EB_APPLICATION_NAME is required}"
TARGET="${TARGET_ENVIRONMENT:?TARGET_ENVIRONMENT is required}"
PRODUCTION="${PRODUCTION_ENVIRONMENT:?PRODUCTION_ENVIRONMENT is required}"
VERSION_LABEL="${VERSION_LABEL:?VERSION_LABEL is required}"
ARTIFACT_BUCKET="${ARTIFACT_BUCKET:?ARTIFACT_BUCKET is required}"
ARTIFACT_KEY="${ARTIFACT_KEY:?ARTIFACT_KEY is required}"

if [[ "$TARGET" == "$PRODUCTION" ]]; then
  echo "Refusing to deploy directly to the production environment"
  exit 1
fi

aws elasticbeanstalk create-application-version \
  --application-name "$APPLICATION" \
  --version-label "$VERSION_LABEL" \
  --source-bundle S3Bucket="$ARTIFACT_BUCKET",S3Key="$ARTIFACT_KEY" \
  --region "$REGION"

aws elasticbeanstalk update-environment \
  --application-name "$APPLICATION" \
  --environment-name "$TARGET" \
  --version-label "$VERSION_LABEL" \
  --option-settings "Namespace=aws:elasticbeanstalk:application:environment,OptionName=APP_VERSION,Value=$VERSION_LABEL" \
  --region "$REGION"

aws elasticbeanstalk wait environment-updated \
  --application-name "$APPLICATION" \
  --environment-name "$TARGET" \
  --region "$REGION"

TARGET_CNAME="$(aws elasticbeanstalk describe-environments \
  --application-name "$APPLICATION" --environment-names "$TARGET" \
  --query 'Environments[0].CNAME' --output text --region "$REGION")"

for attempt in {1..20}; do
  STATUS="$(aws elasticbeanstalk describe-environments \
    --application-name "$APPLICATION" --environment-names "$TARGET" \
    --query 'Environments[0].HealthStatus' --output text --region "$REGION")"
  HEALTH="$(aws elasticbeanstalk describe-environments \
    --application-name "$APPLICATION" --environment-names "$TARGET" \
    --query 'Environments[0].Health' --output text --region "$REGION")"
  if [[ "$STATUS" == "Ok" && "$HEALTH" == "Green" ]]; then
    break
  fi
  sleep 15
done

if [[ "$STATUS" != "Ok" || "$HEALTH" != "Green" ]]; then
  echo "Inactive environment failed health checks"
  exit 1
fi

curl --fail --retry 20 --retry-delay 10 "http://$TARGET_CNAME/health"
curl --fail "http://$TARGET_CNAME/version" | grep "\"version\":\"$VERSION_LABEL\"" >/dev/null

aws elasticbeanstalk swap-environment-cnames \
  --source-environment-name "$PRODUCTION" \
  --destination-environment-name "$TARGET" \
  --region "$REGION"

PRODUCTION_CNAME="$(aws elasticbeanstalk describe-environments \
  --application-name "$APPLICATION" --environment-names "$TARGET" \
  --query 'Environments[0].CNAME' --output text --region "$REGION")"

if ! curl --fail --retry 20 --retry-delay 10 "http://$PRODUCTION_CNAME/health"; then
  aws elasticbeanstalk swap-environment-cnames \
    --source-environment-name "$PRODUCTION" \
    --destination-environment-name "$TARGET" \
    --region "$REGION"
  echo "Post-deployment health check failed; CNAMEs reverted"
  exit 1
fi

if ! curl --fail "http://$PRODUCTION_CNAME/version" | grep "\"version\":\"$VERSION_LABEL\"" >/dev/null; then
  aws elasticbeanstalk swap-environment-cnames \
    --source-environment-name "$PRODUCTION" \
    --destination-environment-name "$TARGET" \
    --region "$REGION"
  echo "Post-deployment version check failed; CNAMEs reverted"
  exit 1
fi
echo "Deployment promoted to $TARGET"
