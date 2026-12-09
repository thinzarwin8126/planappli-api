#!/bin/bash
# テスト No.6: EC2 にパブリック IP がなく、インターネットから直接届かないこと
ASG="${1:?usage: $0 <asg-name>}"
IDS=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[].InstanceId' --output text)
# shellcheck disable=SC2086
aws ec2 describe-instances --instance-ids $IDS \
  --query 'Reservations[].Instances[].{id:InstanceId,az:Placement.AvailabilityZone,publicIp:PublicIpAddress,privateIp:PrivateIpAddress}' \
  --output table
echo "publicIp が None なら OK"
