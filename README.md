# plan-api: AWS 東京リージョン・2AZ の無停止デプロイ構成

申込画面を想定した小さな Python（FastAPI）アプリを、EC2 Auto Scaling + ALB で 2 つの AZ に配置し、
GitHub Actions → ECR → CodeDeploy のローリングデプロイで無停止リリースする構成です。インフラはすべて Terraform で管理します。

```
Users → Route 53 → WAF + ALB → EC2 (Docker) × 2AZ（Auto Scaling, private subnet）
GitHub Actions: PR チェック → ビルド（SHA タグ）→ ECR → 承認 → CodeDeploy（1 台ずつ）
CloudWatch アラーム → 自動ロールバック ＋ SNS メール通知
```

## フォルダ構成

| パス | 内容 |
| --- | --- |
| `app/` | FastAPI アプリ（`/`, `/apply`, `/health`, `/version`）と入力チェック `validator.py` |
| `tests/unit/` | 単体テスト（pytest） |
| `tests/integration/` | 起動したコンテナへの結合テスト |
| `Dockerfile` | アプリのイメージ |
| `appspec.yml`, `scripts/deploy/` | CodeDeploy のフック（停止 → pull → 起動 → ヘルスチェック） |
| `infra/` | Terraform（VPC, ALB, ASG, IAM, ECR, S3, Parameter Store, CodeDeploy, CloudWatch, SNS, WAF） |
| `.github/workflows/` | `ci.yml`（PR チェック）, `main-cd.yml`（ビルドとデプロイ） |
| `scripts/test/` | 動作確認用スクリプト |

## 1. ローカルでテスト

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
ruff check . && pytest -q

docker build -t plan-api:local .        # Apple Silicon でもローカル確認は可（本番イメージは CI で amd64 をビルド）
docker run -d --name local -p 8000:8000 plan-api:local
BASE_URL=http://localhost:8000 pytest -q tests/integration
docker rm -f local
```

## 2. インフラを作る

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars   # github_repo と alert_email を編集
terraform fmt -recursive   # CI の fmt チェックに合わせて整形（最初に一度）
terraform init
terraform plan
terraform apply          # 10〜15 分ほど
terraform output github_variables
```

- SNS の確認メールが届くので、**Confirm subscription** を押す。
- 検証中にコストを下げたいときは `single_nat_gateway = true`。
- HTTPS にするときは `domain_name` と `hosted_zone_id` を設定（ACM 証明書は無料、ドメイン代は別）。

## 3. GitHub を設定する

1. **Settings → Secrets and variables → Actions → Variables** に、`terraform output github_variables` の 8 つの値を同じ名前で登録する。
   アクセスキーは登録しない（OIDC で一時的な認証情報を使う）。
2. **Settings → Environments → New environment** で `production` を作り、**Required reviewers** に自分を追加する（承認ゲート）。
   同じ画面の **Deployment branches** を `main` のみに制限する（OIDC の信頼条件 `environment:production` を main 以外から使わせないため）。
   ※ 非公開リポジトリで Required reviewers を使うには GitHub の有料プランが必要。無料なら公開リポジトリにする。
3. **Settings → Branches** で `main` を保護し、PR 必須・`ci` の成功必須にする。

## 4. デプロイ

`main` にマージすると `main-cd` が動き、テスト → ビルド → 承認待ち → CodeDeploy の順に進みます。
初回デプロイが成功すると、ALB のターゲットが healthy になり、`terraform output app_url` で画面が開きます。

## 5. テスト（16 項目）

| No | テスト | 方法 | 合格条件 |
| --- | --- | --- | --- |
| 1 | Lint | CI（`ruff`） | エラーなし |
| 2 | 単体テスト | CI（`pytest tests/unit`） | すべて pass |
| 3 ⭐ | Docker 結合テスト | CI（コンテナ起動 → `tests/integration`） | `/health` が 200 |
| 4 | Terraform 検証 | CI（`fmt -check`, `validate`）＋ `terraform plan` | エラーなし |
| 5 ⭐ | ALB 経由の疎通 | `scripts/test/curl_loop.sh <app_url>` | 200 が続き、`instance` が 2 種類交互に出る |
| 6 | 直接アクセス不可 | `scripts/test/security_check.sh <asg_name>` | EC2 にパブリック IP がない |
| 7 | WAF | `scripts/test/waf_check.sh <app_url>` | SQLi パターンとレート超過が 403 |
| 8 | OIDC | `main` 以外のブランチで `main-cd` を手動実行 | AWS の認証で失敗する |
| 9 | イメージタグ | ECR コンソール | コミット SHA のタグがある |
| 10 | 承認ゲート | `main` にマージ | `deploy` が承認待ちで止まる |
| 11 ⭐ | 無停止デプロイ | `curl_loop.sh` を動かしたまま新しい版をデプロイ | エラー 0 件で `version` が新しい SHA に変わる |
| 12 ⭐ | ヘルスチェック失敗でロールバック | Actions → main-cd → Run workflow（main）で `break_health` にチェック | 1 台目の ValidateService で失敗 → 自動で旧版に戻る |
| 13 ⭐ | アラームでロールバック＋通知 | デプロイ中に `scripts/test/alarm_rollback.sh <alarm_5xx_name>` | Rolled back になり、SNS メールが届く |
| 14 ⭐ | EC2 障害の自己修復 | `curl_loop.sh` を動かしたまま `scripts/test/terminate_one.sh <asg_name>` | サービスが続き、ASG が新しい EC2 を起動する |
| 15 | ログ | CloudWatch Logs `/plan-api/prod/app` | 申込のログが出ていて、個人情報がマスクされている |
| 16 | 受付停止フラグ | `scripts/test/toggle_accepting.sh false` → 30 秒後に申込 → `true` で戻す | デプロイせずに `/apply` が 503 になり、戻すと 200 |

面接用に撮っておく画面: No.11 のターミナル、No.12/13 の CodeDeploy「Rolled back」と SNS メール、No.14 の ASG アクティビティ履歴。

No.12 はコードを変えずに設定だけで壊すので、CI のテストはそのまま通ります。No.13 のアラームは 1 分ほどで自動で OK に戻ります。

## 6. 設計の判断

- **ローリング（in-place）を選んだ理由**: CodeDeploy のブルー/グリーン（EC2）は Auto Scaling グループを複製するため、Terraform の管理とずれやすい。まずはシンプルさとコストを優先し、ALB と連携したローリングで無停止にした。切り戻しの速さが必要になればブルー/グリーンを検討する。
- **ECS ではなく EC2 の理由**: まずデプロイ・監視・ロールバックの仕組みを固めるため。コンテナで動かしているので ECS Fargate への移行もしやすい。
- **OIDC**: GitHub に AWS のキーを保存しない。IAM ロールは `main` ブランチと `production` 環境だけを信頼する。
- **イメージタグ = コミット SHA（上書き禁止）**: どのコードが本番にあるか追跡でき、ロールバック先も明確。
- **Parameter Store**: プラン一覧と受付停止フラグをコードから分離。アプリが 30 秒ごとに読むので、デプロイせずに受付を止められる（`scripts/test/toggle_accepting.sh`）。
- **ASG のヘルスチェックは EC2**: 初回デプロイ前はアプリが無く ALB のチェックに失敗するため。初回デプロイ後は `asg_health_check_type = "ELB"` にしてもよい。

## 7. 未実装（次のステップ）

- staging 環境（別 AWS アカウント、同じ Terraform を小さいサイズで）とスモークテスト
- Trivy などのイメージスキャンを CI に追加
- ECS Fargate への移行、データの保存（DynamoDB / RDS）

## 8. 削除（コスト）

NAT Gateway（AZ ごと）、ALB、WAF は動かしている間ずっと課金されます（目安は 1 日数ドル）。終わったら削除してください。

```bash
cd infra && terraform destroy
```



