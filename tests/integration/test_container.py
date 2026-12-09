"""起動したコンテナに HTTP で接続する結合テスト。

BASE_URL を指定したときだけ動く（CI では docker run 後に実行）。
"""
import os

import pytest
import requests

BASE_URL = os.getenv("BASE_URL")
pytestmark = pytest.mark.skipif(not BASE_URL, reason="BASE_URL が未設定")


def test_health_returns_200():
    res = requests.get(f"{BASE_URL}/health", timeout=5)
    assert res.status_code == 200


def test_apply_end_to_end():
    body = {
        "plan": "Light",
        "name": "テスト",
        "email": "test@example.com",
        "phone": "0312345678",
        "postal_code": "1000001",
    }
    res = requests.post(f"{BASE_URL}/apply", json=body, timeout=5)
    assert res.status_code == 200
    assert res.json()["receipt"].startswith("R-")


def test_version_is_exposed():
    assert "version" in requests.get(f"{BASE_URL}/version", timeout=5).json()
