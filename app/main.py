"""プラン申込サービス（デモ用）。

- GET  /         申込フォーム
- POST /apply    入力チェック → 受付番号を発行
- GET  /health   ALB と CodeDeploy のヘルスチェック用
- GET  /version  デプロイされているバージョン（コミットSHA）と EC2 のインスタンスID

受付停止フラグ（Parameter Store）を "false" にすると、デプロイせずに 30 秒以内に /apply が 503 になる。
"""
import json
import logging
import os
import sys
import uuid
from datetime import datetime, timezone

from fastapi import FastAPI, Request
from fastapi.responses import HTMLResponse, JSONResponse

import config
from validator import mask, validate_application

# テスト No.12（ヘルスチェック失敗時のロールバック）用。
# main-cd を手動実行するときに break_health を true にすると、この値が true で渡される。
# コードは変えないので、CI のテストはそのまま通る。
HEALTH_OK = os.getenv("BREAK_HEALTH", "false").lower() != "true"

APP_VERSION = os.getenv("APP_VERSION", "local")
INSTANCE_ID = os.getenv("INSTANCE_ID", "local")
# プラン一覧と受付停止フラグは config.py が Parameter Store から読む（30 秒キャッシュ）

logging.basicConfig(stream=sys.stdout, level=logging.INFO, format="%(message)s")
log = logging.getLogger("plan-api")

app = FastAPI(title="plan-api")


def log_json(**fields):
    fields["ts"] = datetime.now(timezone.utc).isoformat()
    fields["version"] = APP_VERSION
    fields["instance"] = INSTANCE_ID
    log.info(json.dumps(fields, ensure_ascii=False))


@app.get("/health")
def health():
    if not HEALTH_OK:
        return JSONResponse({"status": "ng"}, status_code=500)
    return {"status": "ok"}


@app.get("/version")
def version():
    return {"version": APP_VERSION, "instance": INSTANCE_ID}


@app.get("/", response_class=HTMLResponse)
def form():
    options = "".join(f'<option value="{p}">{p}</option>' for p in config.plans())
    return f"""<!doctype html>
<html lang="ja"><head><meta charset="utf-8"><title>プラン申込</title></head>
<body style="font-family:sans-serif;max-width:480px;margin:40px auto">
<h1>プラン申込</h1>
<p style="color:#888">version {APP_VERSION} / {INSTANCE_ID}</p>
<form id="f">
  <p>プラン <select name="plan">{options}</select></p>
  <p>氏名 <input name="name"></p>
  <p>メール <input name="email"></p>
  <p>電話番号 <input name="phone" placeholder="09012345678"></p>
  <p>郵便番号 <input name="postal_code" placeholder="100-0001"></p>
  <button type="button" onclick="send()">申し込む</button>
</form>
<pre id="r"></pre>
<script>
async function send() {{
  const body = Object.fromEntries(new FormData(document.getElementById('f')));
  const res = await fetch('/apply', {{method:'POST', headers:{{'Content-Type':'application/json'}}, body: JSON.stringify(body)}});
  document.getElementById('r').textContent = JSON.stringify(await res.json(), null, 2);
}}
</script>
</body></html>"""


@app.post("/apply")
async def apply(request: Request):
    if not config.accepting():
        log_json(event="apply_rejected", reason="not_accepting")
        return JSONResponse({"message": "現在、申込の受付を停止しています"}, status_code=503)

    try:
        data = await request.json()
    except Exception:
        return JSONResponse({"message": "JSON形式で送信してください"}, status_code=400)
    if not isinstance(data, dict):
        return JSONResponse({"message": "JSON形式で送信してください"}, status_code=400)

    errors = validate_application(data, config.plans())
    if errors:
        log_json(event="apply_invalid", fields=sorted(errors))
        return JSONResponse({"errors": errors}, status_code=422)

    receipt = "R-" + uuid.uuid4().hex[:10].upper()
    # 個人情報はマスクしてログに残す
    log_json(
        event="apply_accepted",
        receipt=receipt,
        plan=data["plan"],
        name=mask(data["name"], 1),
        email=mask(data["email"]),
        phone=mask(str(data["phone"]).replace("-", ""), 3),
    )
    return {"receipt": receipt, "plan": data["plan"]}
