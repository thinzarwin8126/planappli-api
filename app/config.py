"""Parameter Store から設定を読む（30 秒キャッシュ）。

- 受付停止フラグ（accepting）とプラン一覧（plans）を、デプロイせずに切り替えられる。
- PARAM_PREFIX が無いとき（ローカル・CI）は環境変数の値を使う。
- Parameter Store に届かないときは、最後に読めた値（なければ環境変数の値）を使い続ける。
"""
import logging
import os
import time

log = logging.getLogger("plan-api")

PARAM_PREFIX = os.getenv("PARAM_PREFIX", "")
REGION = os.getenv("AWS_REGION", "ap-northeast-1")
TTL_SECONDS = int(os.getenv("CONFIG_TTL_SECONDS", "30"))

_client = None
_cache: dict[str, tuple[float, str]] = {}


def _ssm():
    global _client
    if _client is None:
        import boto3  # ローカルでは使わないので遅延 import

        _client = boto3.client("ssm", region_name=REGION)
    return _client


def get(name: str, default: str) -> str:
    """Parameter Store の値。キャッシュが新しければそれを返す。"""
    if not PARAM_PREFIX:
        return default

    now = time.monotonic()
    cached = _cache.get(name)
    if cached and now - cached[0] < TTL_SECONDS:
        return cached[1]

    try:
        value = _ssm().get_parameter(Name=f"{PARAM_PREFIX}/{name}")["Parameter"]["Value"]
        _cache[name] = (now, value)
        return value
    except Exception as e:  # 取得できなくてもサービスは止めない
        log.warning(f'{{"event": "config_fetch_failed", "name": "{name}", "error": "{type(e).__name__}"}}')
        return cached[1] if cached else default


def accepting() -> bool:
    return get("accepting", os.getenv("ACCEPTING", "true")).strip().lower() == "true"


def plans() -> list[str]:
    raw = get("plans", os.getenv("PLANS", "Light,Standard,Premium"))
    return [p.strip() for p in raw.split(",") if p.strip()]
