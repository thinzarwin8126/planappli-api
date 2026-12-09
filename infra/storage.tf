# コンテナイメージ（タグはコミット SHA。上書き禁止）
resource "aws_ecr_repository" "app" {
  name                 = local.name
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "keep last 20 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 20
      }
      action = { type = "expire" }
    }]
  })
}

# CodeDeploy のリビジョン（appspec.yml とスクリプトの zip）置き場
resource "aws_s3_bucket" "artifacts" {
  bucket        = "${local.name}-codedeploy-${local.account_id}"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  versioning_configuration {
    status = "Enabled"
  }
}

# アプリの設定
resource "aws_ssm_parameter" "plans" {
  name  = "${local.param_path}/plans"
  type  = "String"
  value = var.plans
}

# 申込の受付停止フラグ。"false" にすると、デプロイせずに 30 秒以内に受付が止まる（アプリが 30 秒ごとに読む）
resource "aws_ssm_parameter" "accepting" {
  name  = "${local.param_path}/accepting"
  type  = "String"
  value = "true"

  lifecycle {
    ignore_changes = [value] # 運用で切り替える値なので Terraform では上書きしない
  }
}
