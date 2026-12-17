"""
FraudShield ML prediction service.

    cd ml-service
    pip install -r requirements.txt
    uvicorn app:app --host 0.0.0.0 --port 8000

Endpoints
    GET  /health        service and model status
    POST /predict       risk assessment for one transaction (called by the Spring Boot backend)
    GET  /model/info    model name, thresholds and test metrics
"""
import os
import time
from typing import Literal

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, ConfigDict, Field

from prediction.predictor import DEFAULT_MODEL_DIR, FraudPredictor

predictor = FraudPredictor(os.environ.get("FRAUDSHIELD_MODEL_DIR", DEFAULT_MODEL_DIR))

app = FastAPI(title="FraudShield ML service", version="1.0.0")


class PredictRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    type: Literal["payment", "transfer", "cashOut", "cashIn", "debit"]
    amount: float = Field(gt=0)
    hourOfDay: int = Field(ge=0, le=23)
    senderBalanceBefore: float = Field(ge=0)


class PredictResponse(BaseModel):
    level: Literal["low", "medium", "high"]
    probability: float
    explanation: str
    indicators: list[str]
    modelName: str
    latencyMs: float


@app.get("/health")
def health():
    return {"status": "UP", "modelName": predictor.model_name}


@app.post("/predict", response_model=PredictResponse)
def predict(req: PredictRequest):
    t0 = time.perf_counter()
    try:
        a = predictor.assess(req.type, req.amount, req.hourOfDay, req.senderBalanceBefore)
    except ValueError as ex:
        raise HTTPException(status_code=400, detail=str(ex))
    return PredictResponse(
        level=a.level, probability=round(a.probability, 6), explanation=a.explanation,
        indicators=a.indicators, modelName=a.model_name,
        latencyMs=round((time.perf_counter() - t0) * 1000, 3),
    )


@app.get("/model/info")
def model_info():
    m = predictor.metadata
    return {
        "modelName": m["model_name"],
        "algorithm": m.get("algorithm"),
        "trainedAt": m["trained_at"],
        "dataset": m["dataset"],
        "features": m["features"],
        "thresholds": m["thresholds"],
        "test": m["test"],
    }
