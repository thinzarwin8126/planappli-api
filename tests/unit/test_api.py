from fastapi.testclient import TestClient

import main

client = TestClient(main.app)
VALID = {
    "plan": "Standard",
    "name": "山田 太郎",
    "email": "taro@example.com",
    "phone": "09012345678",
    "postal_code": "100-0001",
}


def test_health():
    assert client.get("/health").json() == {"status": "ok"}


def test_apply_returns_receipt():
    res = client.post("/apply", json=VALID)
    assert res.status_code == 200
    assert res.json()["receipt"].startswith("R-")


def test_apply_with_errors_returns_422():
    res = client.post("/apply", json={**VALID, "email": "x"})
    assert res.status_code == 422
    assert "email" in res.json()["errors"]


def test_apply_stopped_returns_503(monkeypatch):
    monkeypatch.setattr(main.config, "accepting", lambda: False)
    assert client.post("/apply", json=VALID).status_code == 503
