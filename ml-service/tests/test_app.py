"""Run from ml-service/:  python -m pytest tests -q   (needs models/ to contain a trained model)."""
from fastapi.testclient import TestClient

from app import app

client = TestClient(app)


def _predict(**overrides):
    body = {"type": "transfer", "amount": 35000, "hourOfDay": 23, "senderBalanceBefore": 35000}
    body.update(overrides)
    return client.post("/predict", json=body)


def test_health():
    r = client.get("/health")
    assert r.status_code == 200
    assert r.json()["status"] == "UP"


def test_full_balance_transfer_is_high_risk():
    r = _predict()
    assert r.status_code == 200
    data = r.json()
    assert data["level"] == "high"
    assert data["probability"] > 0.9
    assert any("entire balance" in i for i in data["indicators"])


def test_normal_payment_is_low_risk():
    r = _predict(type="payment", amount=1450, hourOfDay=9, senderBalanceBefore=20000)
    assert r.status_code == 200
    assert r.json()["level"] == "low"


def test_cash_out_spelling_from_backend_is_accepted():
    r = _predict(type="cashOut", amount=181, hourOfDay=1, senderBalanceBefore=181)
    assert r.status_code == 200
    assert r.json()["level"] == "high"


def test_invalid_input_is_rejected():
    assert _predict(amount=0).status_code == 422
    assert _predict(hourOfDay=24).status_code == 422
    assert _predict(senderBalanceBefore=-1).status_code == 422
    assert _predict(type="bitcoin").status_code == 422


def test_model_info_has_metrics():
    r = client.get("/model/info")
    assert r.status_code == 200
    data = r.json()
    assert data["modelName"]
    assert "at_high_threshold" in data["test"]
