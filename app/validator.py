"""申込フォームの入力チェック。

サーバー側で必ず検証する（ブラウザ側のチェックは迂回できるため）。
"""
import re

EMAIL_RE = re.compile(r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$")
PHONE_RE = re.compile(r"^0\d{9,10}$")          # 例: 09012345678 / 0312345678
POSTAL_RE = re.compile(r"^\d{3}-?\d{4}$")      # 例: 100-0001 / 1000001


def validate_application(data: dict, allowed_plans: list[str]) -> dict[str, str]:
    """エラーがあれば {項目名: メッセージ} を返す。空の dict なら OK。"""
    errors: dict[str, str] = {}

    name = str(data.get("name", "")).strip()
    if not name:
        errors["name"] = "氏名を入力してください"
    elif len(name) > 50:
        errors["name"] = "氏名は50文字以内で入力してください"

    email = str(data.get("email", "")).strip()
    if not EMAIL_RE.match(email):
        errors["email"] = "メールアドレスの形式が正しくありません"

    phone = str(data.get("phone", "")).replace("-", "").strip()
    if not PHONE_RE.match(phone):
        errors["phone"] = "電話番号の形式が正しくありません"

    postal = str(data.get("postal_code", "")).strip()
    if not POSTAL_RE.match(postal):
        errors["postal_code"] = "郵便番号の形式が正しくありません"

    plan = str(data.get("plan", "")).strip()
    if plan not in allowed_plans:
        errors["plan"] = "プランを選択してください"

    return errors


def mask(value: str, keep: int = 2) -> str:
    """ログに個人情報を残さないためのマスク（先頭だけ残す）。"""
    value = str(value)
    if len(value) <= keep:
        return "*" * len(value)
    return value[:keep] + "*" * (len(value) - keep)
