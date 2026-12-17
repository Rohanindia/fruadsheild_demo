# FraudShield ML service

Python service that scores one transaction for fraud risk. The Spring Boot backend calls it
for every `POST /api/risk/assess`.

```
ml-service/
├── app.py                    FastAPI app: /health, /predict, /model/info
├── preprocessing/features.py feature engineering shared by training and prediction
├── training/common.py        data loading, split, metrics
├── training/compare_models.py  rule vs LR vs RF vs Isolation Forest vs HGB
├── training/train.py         trains the deployed model (Random Forest)
├── prediction/predictor.py   loads the model, returns level + explanation
├── evaluation/               comparison.md, MODEL_SELECTION.md, results.png
├── models/                   fraud_model.joblib + model_metadata.json (committed)
├── data/                     put the PaySim CSV here (not committed)
└── tests/test_app.py         API tests
```

## Run it

```bash
cd ml-service
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app:app --host 0.0.0.0 --port 8000
```

Check: `curl localhost:8000/health` → `{"status":"UP","modelName":"paysim_rf_v1"}`

```bash
curl -X POST localhost:8000/predict -H "Content-Type: application/json" \
  -d '{"type":"cashOut","amount":181,"hourOfDay":1,"senderBalanceBefore":181}'
```

## Reproduce the experiments

```bash
python -m training.compare_models data/PS_20174392719_1491204439457_log.csv   # ~3 min
python -m training.train          data/PS_20174392719_1491204439457_log.csv   # ~2 min
python -m pytest tests -q
```

## Inputs and features

The model only uses the four fields the app sends:

| API field | Features |
| :--- | :--- |
| `type` | `type_code` |
| `amount` | `log_amount`, `amount_to_balance_ratio`, `drains_full_balance` |
| `hourOfDay` | `hour_of_day` (PaySim `step % 24`) |
| `senderBalanceBefore` | `log_balance_before`, `balance_is_zero` |

Risk levels come from thresholds tuned on the validation split (`models/model_metadata.json`):
`high` at probability ≥ 0.435, `medium` at ≥ 0.2175, otherwise `low`.

Results and the reasoning behind the model choice: `evaluation/MODEL_SELECTION.md`.
