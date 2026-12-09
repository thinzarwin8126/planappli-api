#!/bin/bash
# テスト No.14: EC2 を 1 台止めても、サービスが続き ASG が新しい EC2 を起動すること
# 先に別のターミナルで curl_loop.sh を動かしておく
set -euo pipefail
ASG="${1:?usage: $0 <asg-name>}"
ID=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[0].InstanceId' --output text)
read -r -p "Terminate $ID ? [y/N] " ans
[ "$ans" = "y" ] || exit 1
aws ec2 terminate-instances --instance-ids "$ID" >/dev/null
echo "terminated $ID. ASG の動きを 30 秒ごとに表示します（Ctrl+C で終了）"
while true; do
  aws autoscaling describe-scaling-activities --auto-scaling-group-name "$ASG" --max-items 3 \
    --query 'Activities[].[StartTime,StatusCode,Description]' --output table
  sleep 30
done
