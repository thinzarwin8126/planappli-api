#!/bin/bash
# 受付停止フラグの確認: デプロイせずに申込の受付を止める / 再開する
# 使い方: ./scripts/test/toggle_accepting.sh false|true [param_prefix] [app_url]
set -euo pipefail
VALUE="${1:?usage: $0 false|true [param_prefix] [app_url]}"
PREFIX="${2:-/plan-api/prod}"
URL="${3:-}"
aws ssm put-parameter --name "$PREFIX/accepting" --value "$VALUE" --overwrite >/dev/null
echo "set $PREFIX/accepting = $VALUE（アプリには 30 秒以内に反映）"
if [ -n "$URL" ]; then
  sleep 35
  curl -s -o /dev/null -w "POST /apply -> %{http_code}\n" -X POST "$URL/apply" \
    -H 'Content-Type: application/json' \
    -d '{"plan":"Light","name":"テスト","email":"test@example.com","phone":"0312345678","postal_code":"1000001"}'
fi
