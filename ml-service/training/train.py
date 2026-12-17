"""
Train the production model and save it with its thresholds and test metrics.

Random Forest was chosen from evaluation/comparison.md: highest F1 and recall on the test set,
zero false positives, 0.19 MB on disk and about 6 ms per single prediction.

    cd ml-service
    python -m training.train data/PS_20174392719_1491204439457_log.csv

Writes models/fraud_model.joblib and models/model_metadata.json.
"""
import json
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import joblib
import numpy as np
import sklearn
from sklearn.ensemble import RandomForestClassifier

from preprocessing.features import FEATURE_NAMES, TYPE_CODES  # noqa: F401
from training.common import SEED, best_f1_threshold, load_paysim, metrics_at, ranking_metrics, split

MODEL_DIR = Path(__file__).resolve().parent.parent / "models"
MODEL_NAME = "paysim_rf_v1"


def recall_threshold(y, proba, target_recall):
    pos = np.sort(proba[y == 1])
    idx = int(np.floor((1 - target_recall) * len(pos)))
    return float(pos[max(idx, 0)])


def main():
    csv_path = sys.argv[1]
    MODEL_DIR.mkdir(exist_ok=True)

    df = load_paysim(csv_path)
    X_tr, y_tr, X_val, y_val, X_te, y_te = split(df)
    print(f"Loaded {len(df):,} rows, fraud rate {df['isFraud'].mean():.4%}")

    # Same settings as in training/compare_models.py
    model = RandomForestClassifier(
        n_estimators=100, max_samples=0.25, min_samples_leaf=2, n_jobs=-1, random_state=SEED,
    )
    t0 = time.time()
    model.fit(X_tr, y_tr)
    print(f"Trained in {time.time() - t0:.0f}s")

    p_val = model.predict_proba(X_val)[:, 1]
    p_te = model.predict_proba(X_te)[:, 1]
    high_t = best_f1_threshold(y_val, p_val)
    medium_t = min(recall_threshold(y_val, p_val, 0.995), high_t * 0.5)

    rule = ((X_te["type_code"].isin([TYPE_CODES["TRANSFER"], TYPE_CODES["CASH_OUT"]]))
            & (X_te["drains_full_balance"] == 1)).astype(int).to_numpy()

    model.set_params(n_jobs=1)   # one request = one row; thread start-up would only add latency
    meta = {
        "model_name": MODEL_NAME,
        "algorithm": "RandomForestClassifier (100 trees)",
        "trained_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "sklearn_version": sklearn.__version__,
        "dataset": {
            "name": "PaySim (synthetic mobile-money transactions)",
            "rows": int(len(df)), "fraud_rows": int(df["isFraud"].sum()),
            "split": "stratified 70/15/15 train/val/test, seed 42",
            "train_rows": int(len(y_tr)), "val_rows": int(len(y_val)), "test_rows": int(len(y_te)),
            "test_fraud_rows": int(y_te.sum()),
        },
        "features": FEATURE_NAMES,
        "api_inputs": ["type", "amount", "hourOfDay", "senderBalanceBefore"],
        "thresholds": {"medium": medium_t, "high": high_t},
        "test": {
            **ranking_metrics(y_te, p_te),
            "at_high_threshold": metrics_at(y_te, p_te, high_t),
            "at_medium_threshold": metrics_at(y_te, p_te, medium_t),
        },
        "baselines_on_test": {
            "always_legit_accuracy": float(1 - y_te.mean()),
            "rule_transfer_or_cashout_draining_full_balance": metrics_at(y_te, rule, 0.5),
        },
    }
    joblib.dump(model, MODEL_DIR / "fraud_model.joblib", compress=3)
    (MODEL_DIR / "model_metadata.json").write_text(json.dumps(meta, indent=2))
    print(json.dumps(meta["test"]["at_high_threshold"], indent=2))


if __name__ == "__main__":
    main()
