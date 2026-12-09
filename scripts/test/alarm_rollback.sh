#!/bin/bash
# テスト No.13: デプロイ中にアラームを ALARM にして、自動ロールバックと SNS 通知を確認する
# 使い方: main にマージしてデプロイが始まったら実行
set -euo pipefail
ALARM="${1:?usage: $0 <alarm-name>}"
aws cloudwatch set-alarm-state --alarm-name "$ALARM" --state-value ALARM \
  --state-reason "manual test: rollback on alarm"
echo "set $ALARM to ALARM. CodeDeploy のコンソールで Stopped → Rolled back を確認し、メールも確認してください"
