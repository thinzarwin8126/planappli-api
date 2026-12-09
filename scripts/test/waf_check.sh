#!/bin/bash
# テスト No.7: WAF が SQLi パターンとレート超過をブロックすること
URL="${1:?usage: $0 http://<alb-dns>}"
echo "SQLi pattern (expect 403):"
curl -s -o /dev/null -w "%{http_code}\n" "$URL/version?id=1%27%20OR%20%271%27%3D%271"
echo "rate limit: 300 requests (後半が 403 になれば OK。反映まで数十秒かかることがある)"
for i in $(seq 1 300); do curl -s -o /dev/null -w "%{http_code} " "$URL/health"; done
echo
