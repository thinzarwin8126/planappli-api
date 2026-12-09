#!/bin/bash
# 新しいコンテナを起動する（ログは CloudWatch Logs へ）
set -euo pipefail
cd /opt/plan-api/revision
# shellcheck disable=SC1091
source ./release.env
INSTANCE_ID=$(grep '^INSTANCE_ID=' /opt/plan-api/app.env | cut -d= -f2)

docker rm -f plan-api >/dev/null 2>&1 || true
docker run -d --name plan-api --restart always \
  -p 80:8000 \
  --env-file /opt/plan-api/app.env \
  --log-driver awslogs \
  --log-opt awslogs-region="$AWS_REGION" \
  --log-opt awslogs-group="$LOG_GROUP" \
  --log-opt awslogs-stream="$INSTANCE_ID" \
  "$IMAGE_URI"
