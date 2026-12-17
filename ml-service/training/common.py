"""Shared data loading, splitting and metric helpers for training and comparison."""
import numpy as np
import pandas as pd
from sklearn.metrics import (
    average_precision_score, confusion_matrix, precision_recall_curve, roc_auc_score,
)
from sklearn.model_selection import train_test_split

from preprocessing.features import build_features

SEED = 42


def load_paysim(csv_path: str) -> pd.DataFrame:
    """Load only the columns the app can actually supply, plus the label."""
    df = pd.read_csv(
        csv_path,
        usecols=["step", "type", "amount", "oldbalanceOrg", "isFraud"],
        dtype={"step": "int32", "type": "category", "amount": "float64",
               "oldbalanceOrg": "float64", "isFraud": "int8"},
    )
    # PaySim 'step' = one hour of simulated time -> hour of day 0..23
    df["hourOfDay"] = (df["step"] % 24).astype("int16")
    return df.rename(columns={"oldbalanceOrg": "senderBalanceBefore"})


def split(df: pd.DataFrame):
    """Stratified 70 / 15 / 15 split: train / validation (thresholds) / test (final report)."""
    X = build_features(df)
    y = df["isFraud"].to_numpy()
    X_tr, X_tmp, y_tr, y_tmp = train_test_split(X, y, test_size=0.30, stratify=y, random_state=SEED)
    X_val, X_te, y_val, y_te = train_test_split(X_tmp, y_tmp, test_size=0.50, stratify=y_tmp, random_state=SEED)
    return X_tr, y_tr, X_val, y_val, X_te, y_te


def best_f1_threshold(y, score) -> float:
    prec, rec, thr = precision_recall_curve(y, score)
    f1 = 2 * prec[:-1] * rec[:-1] / np.clip(prec[:-1] + rec[:-1], 1e-12, None)
    return float(thr[int(np.argmax(f1))])


def metrics_at(y, score, threshold) -> dict:
    pred = (score >= threshold).astype(int)
    tn, fp, fn, tp = confusion_matrix(y, pred, labels=[0, 1]).ravel()
    precision = tp / (tp + fp) if tp + fp else 0.0
    recall = tp / (tp + fn) if tp + fn else 0.0
    f1 = 2 * precision * recall / (precision + recall) if precision + recall else 0.0
    return {
        "threshold": float(threshold),
        "precision": float(precision),
        "recall": float(recall),
        "f1": float(f1),
        "false_positive_rate": float(fp / (fp + tn)) if fp + tn else 0.0,
        "accuracy": float((tp + tn) / len(y)),
        "confusion_matrix": {"tn": int(tn), "fp": int(fp), "fn": int(fn), "tp": int(tp)},
    }


def ranking_metrics(y, score) -> dict:
    return {"roc_auc": float(roc_auc_score(y, score)),
            "pr_auc": float(average_precision_score(y, score))}
