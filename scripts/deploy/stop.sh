#!/bin/bash
# 古いコンテナを止める（初回デプロイ時は何もない）
set -u
docker stop plan-api >/dev/null 2>&1 || true
docker rm plan-api >/dev/null 2>&1 || true
exit 0
