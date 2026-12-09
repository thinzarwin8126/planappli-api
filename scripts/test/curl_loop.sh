#!/bin/bash
# テスト No.5 / No.11 / No.14
# 0.5 秒ごとに /version を呼び、ステータス・バージョン・インスタンスIDを表示する。Ctrl+C で集計を表示。
# 使い方: ./scripts/test/curl_loop.sh http://<ALBのDNS名>
URL="${1:?usage: $0 http://<alb-dns>}"
total=0; errors=0
summary() {
  echo
  echo "total=$total  errors=$errors"
  exit 0
}
trap summary INT
while true; do
  total=$((total + 1))
  res=$(curl -s -o /tmp/plan-api-res -w "%{http_code}" --max-time 3 "$URL/version")
  if [ "$res" != "200" ]; then
    errors=$((errors + 1))
    echo "$(date +%T)  $res  ERROR"
  else
    echo "$(date +%T)  $res  $(cat /tmp/plan-api-res)"
  fi
  sleep 0.5
done
