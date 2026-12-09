output "app_url" {
  value = local.use_https ? "https://${var.domain_name}" : "http://${aws_lb.app.dns_name}"
}

output "alb_dns_name" {
  value = aws_lb.app.dns_name
}

# ---- GitHub の Repository variables に設定する値 ----
output "github_variables" {
  value = {
    AWS_REGION         = var.region
    AWS_ROLE_ARN       = aws_iam_role.github.arn
    ECR_REPOSITORY_URI = aws_ecr_repository.app.repository_url
    ARTIFACT_BUCKET    = aws_s3_bucket.artifacts.bucket
    CODEDEPLOY_APP     = aws_codedeploy_app.app.name
    CODEDEPLOY_GROUP   = aws_codedeploy_deployment_group.app.deployment_group_name
    PARAM_PREFIX       = local.param_path
    LOG_GROUP          = aws_cloudwatch_log_group.app.name
  }
}

# ---- テストスクリプトで使う値 ----
output "asg_name" {
  value = aws_autoscaling_group.app.name
}

output "alarm_5xx_name" {
  value = aws_cloudwatch_metric_alarm.target_5xx.alarm_name
}

output "target_group_arn" {
  value = aws_lb_target_group.app.arn
}
