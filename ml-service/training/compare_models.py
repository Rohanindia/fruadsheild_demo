"""
Compare the four detection approaches from the project plan, plus gradient boosting,
under one protocol: same features, same split, thresholds tuned on validation only,
final numbers on the untouched test set.

    cd ml-service
    python -m training.compare_models data/PS_20174392719_1491204439457_log.csv

Writes evaluation/comparison.json, evaluation/comparison.md and evaluation/results.png.
"""
import json
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import sklearn
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import HistGradientBoostingClassifier, IsolationForest, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

from preprocessing.features import FEATURE_NAMES, TYPE_CODES
from training.common import best_f1_threshold, load_paysim, metrics_at, ranking_metrics, split, SEED

OUT = Path(__file__).resolve().parent.parent / "evaluation"
NUMERIC = [f for f in FEATURE_NAMES if f != "type_code"]


class RuleBaseline:
    """Flag a transfer or cash-out that sends the sender's entire balance."""
    name = "Rule-based baseline"

    def fit(self, X, y):
        return self

    def score(self, X):
        is_tc = X["type_code"].isin([TYPE_CODES["TRANSFER"], TYPE_CODES["CASH_OUT"]])
        return (is_tc & (X["drains_full_balance"] == 1)).astype(float).to_numpy()


class Supervised:
    def __init__(self, name, estimator):
        self.name, self.est = name, estimator

    def fit(self, X, y):
        self.est.fit(X, y)
        return self

    def score(self, X):
        return self.est.predict_proba(X)[:, 1]


class Anomaly:
    """Isolation Forest is unsupervised: it is fitted WITHOUT labels. Labels are used
    only on the validation split to choose the anomaly-score threshold."""
    def __init__(self, name, estimator):
        self.name, self.est = name, estimator

    def fit(self, X, y):
        self.est.fit(X)
        return self

    def score(self, X):
        return -self.est.score_samples(X)   # higher = more anomalous


def build_models():
    pre = ColumnTransformer([
        ("type", OneHotEncoder(handle_unknown="ignore"), ["type_code"]),
        ("num", StandardScaler(), NUMERIC),
    ])
    return [
        RuleBaseline(),
        Supervised("Logistic Regression", Pipeline([
            ("pre", pre),
            ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
        ])),
        Supervised("Random Forest", RandomForestClassifier(
            n_estimators=100, max_samples=0.25, min_samples_leaf=2, n_jobs=-1, random_state=SEED)),
        Anomaly("Isolation Forest", IsolationForest(
            n_estimators=200, max_samples=256, contamination="auto", n_jobs=-1, random_state=SEED)),
        Supervised("Gradient Boosting (HGB)", HistGradientBoostingClassifier(
            max_iter=400, learning_rate=0.1, max_leaf_nodes=63, min_samples_leaf=40,
            l2_regularization=1.0, categorical_features=[FEATURE_NAMES.index("type_code")],
            early_stopping=True, validation_fraction=0.1, n_iter_no_change=30, random_state=SEED)),
    ]


def latency_ms(model, X_one, repeats=300):
    """Median wall time of one single-transaction prediction, as the API makes it."""
    times = []
    for _ in range(repeats):
        t = time.perf_counter()
        model.score(X_one)
        times.append(time.perf_counter() - t)
    return float(np.median(times) * 1000)


def main():
    csv_path = sys.argv[1]
    OUT.mkdir(exist_ok=True)
    df = load_paysim(csv_path)
    X_tr, y_tr, X_val, y_val, X_te, y_te = split(df)
    print(f"train {len(y_tr):,}  val {len(y_val):,}  test {len(y_te):,}  (test fraud {y_te.sum():,})")

    results = []
    for m in build_models():
        t0 = time.time()
        m.fit(X_tr, y_tr)
        fit_s = time.time() - t0
        s_val, s_te = m.score(X_val), m.score(X_te)
        thr = 0.5 if isinstance(m, RuleBaseline) else best_f1_threshold(y_val, s_val)
        row = {
            "model": m.name,
            "train_seconds": round(fit_s, 1),
            "latency_ms_single": round(latency_ms(m, X_te.iloc[[0]]), 3),
            **ranking_metrics(y_te, s_te),
            **metrics_at(y_te, s_te, thr),
        }
        results.append(row)
        print(f"{m.name:26} P={row['precision']:.4f} R={row['recall']:.4f} F1={row['f1']:.4f} "
              f"FPR={row['false_positive_rate']:.2e} PR-AUC={row['pr_auc']:.4f} "
              f"fit={fit_s:.0f}s lat={row['latency_ms_single']}ms")

    report = {
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "sklearn_version": sklearn.__version__,
        "protocol": ("Same 7 features built from the 4 API fields; stratified 70/15/15 split, seed 42; "
                     "threshold = best F1 on validation (rule baseline is fixed); all metrics on test."),
        "test_rows": int(len(y_te)), "test_fraud_rows": int(y_te.sum()),
        "results": results,
    }
    (OUT / "comparison.json").write_text(json.dumps(report, indent=2))
    write_markdown(report)
    from evaluation.plot_results import main as plot_results
    plot_results()


def write_markdown(report):
    lines = [
        "# Model comparison (PaySim, test set)",
        "",
        f"Generated {report['generated_at']} with scikit-learn {report['sklearn_version']}.",
        f"Test set: {report['test_rows']:,} transactions, {report['test_fraud_rows']:,} fraud.",
        "",
        f"Protocol: {report['protocol']}",
        "",
        "| Model | Precision | Recall | F1 | False-positive rate | PR-AUC | TP | FP | FN | Train (s) | Latency (ms) |",
        "| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for r in report["results"]:
        cm = r["confusion_matrix"]
        lines.append(
            f"| {r['model']} | {r['precision']:.4f} | {r['recall']:.4f} | {r['f1']:.4f} | "
            f"{r['false_positive_rate']:.2e} | {r['pr_auc']:.4f} | {cm['tp']} | {cm['fp']} | {cm['fn']} | "
            f"{r['train_seconds']} | {r['latency_ms_single']} |")
    (OUT / "comparison.md").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
