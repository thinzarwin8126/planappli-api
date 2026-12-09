#!/bin/bash
# /health が 200 を返すまで待つ。60秒以内に返らなければデプロイ失敗 → 自動ロールバック
for i in $(seq 1 30); do
  if curl -fsS http://localhost/health >/dev/null; then
    echo "healthy after ${i} tries"
    exit 0
  fi
  sleep 2
done
echo "health check failed"
docker logs --tail 50 plan-api || true
exit 1
