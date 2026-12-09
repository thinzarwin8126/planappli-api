#!/bin/bash
# イメージの取得と、Parameter Store から設定を読む
set -euo pipefail
cd /opt/plan-api/revision
# shellcheck disable=SC1091
source ./release.env   # IMAGE_URI, APP_VERSION, AWS_REGION, PARAM_PREFIX, LOG_GROUP, BREAK_HEALTH

REGISTRY="${IMAGE_URI%%/*}"
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$REGISTRY"
docker pull "$IMAGE_URI"

# IMDSv2 でインスタンスIDを取得
TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
INSTANCE_ID=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)

get_param() {
  aws ssm get-parameter --region "$AWS_REGION" --name "$PARAM_PREFIX/$1" --query Parameter.Value --output text
}

cat > /opt/plan-api/app.env <<ENV
APP_VERSION=$APP_VERSION
INSTANCE_ID=$INSTANCE_ID
PLANS=$(get_param plans)
ACCEPTING=$(get_param accepting)
PARAM_PREFIX=$PARAM_PREFIX
AWS_REGION=$AWS_REGION
BREAK_HEALTH=${BREAK_HEALTH:-false}
ENV
chmod 600 /opt/plan-api/app.env
echo "pulled $IMAGE_URI on $INSTANCE_ID"
