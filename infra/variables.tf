variable "project" {
  description = "プロジェクト名（リソース名の接頭辞）"
  type        = string
  default     = "plan-api"
}

variable "env" {
  description = "環境名（prod / staging）"
  type        = string
  default     = "prod"
}

variable "region" {
  type    = string
  default = "ap-northeast-1"
}

variable "azs" {
  type    = list(string)
  default = ["ap-northeast-1a", "ap-northeast-1c"]
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "single_nat_gateway" {
  description = "true にすると NAT Gateway を 1 つだけ作る（検証用にコスト削減）。本番は AZ ごと（false）"
  type        = bool
  default     = false
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "asg_min" {
  type    = number
  default = 2
}

variable "asg_max" {
  type    = number
  default = 4
}

variable "asg_desired" {
  type    = number
  default = 2
}

variable "asg_health_check_type" {
  description = "初回デプロイ前はアプリが無く ALB のヘルスチェックに失敗するので EC2 で始める。初回デプロイ後に ELB へ変えてもよい"
  type        = string
  default     = "EC2"
}

variable "github_repo" {
  description = "GitHub リポジトリ（owner/repo 形式）。OIDC の信頼条件に使う"
  type        = string
}

variable "create_github_oidc_provider" {
  description = "アカウントに GitHub の OIDC プロバイダーが既にあるなら false"
  type        = bool
  default     = true
}

variable "alert_email" {
  description = "アラーム通知を受け取るメールアドレス（SNS の確認メールを承認すること）"
  type        = string
}

variable "enable_waf" {
  type    = bool
  default = true
}

variable "waf_rate_limit" {
  description = "1 つの IP から 5 分間に許可するリクエスト数"
  type        = number
  default     = 100
}

variable "domain_name" {
  description = "HTTPS を使う場合のドメイン（例: app.example.com）。空なら HTTP のみ"
  type        = string
  default     = ""
}

variable "hosted_zone_id" {
  description = "domain_name の Route 53 ホストゾーン ID。空なら HTTP のみ"
  type        = string
  default     = ""
}

variable "plans" {
  description = "申込できるプラン（Parameter Store に保存）"
  type        = string
  default     = "Light,Standard,Premium"
}

variable "github_repo_with_ids" {
  description = "ID 付き形式（owner@OWNER_ID/repo@REPO_ID）。GitHub の OIDC sub がこの形式のときに設定する"
  type        = string
  default     = ""
}
