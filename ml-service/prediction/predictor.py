"""Loads the trained model once and turns one transaction into a risk assessment."""
import json
from dataclasses import dataclass
from pathlib import Path

import joblib
import pandas as pd

from preprocessing.features import build_features, normalise_type

DEFAULT_MODEL_DIR = Path(__file__).resolve().parent.parent / "models"

TYPE_LABELS = {"TRANSFER": "transfer", "CASH_OUT": "cash-out", "PAYMENT": "payment",
               "CASH_IN": "cash-in", "DEBIT": "debit"}


@dataclass(frozen=True)
class Assessment:
    level: str
    probability: float
    explanation: str
    indicators: list
    model_name: str


class FraudPredictor:
    def __init__(self, model_dir: Path = DEFAULT_MODEL_DIR):
        model_dir = Path(model_dir)
        self.model = joblib.load(model_dir / "fraud_model.joblib")
        self.metadata = json.loads((model_dir / "model_metadata.json").read_text())
        self.thresholds = self.metadata["thresholds"]
        self.model_name = self.metadata["model_name"]

    def assess(self, type_: str, amount: float, hour_of_day: int, sender_balance_before: float) -> Assessment:
        if amount <= 0:
            raise ValueError("amount must be greater than 0")
        if not 0 <= int(hour_of_day) <= 23:
            raise ValueError("hourOfDay must be between 0 and 23")
        if sender_balance_before < 0:
            raise ValueError("senderBalanceBefore must be 0 or more")
        canonical = normalise_type(type_)   # raises ValueError for unknown types

        row = pd.DataFrame([{"type": canonical, "amount": float(amount), "hourOfDay": int(hour_of_day),
                             "senderBalanceBefore": float(sender_balance_before)}])
        feats = build_features(row)
        proba = float(self.model.predict_proba(feats)[0, 1])

        if proba >= self.thresholds["high"]:
            level = "high"
            explanation = ("The model scored this transaction as high risk. A high-risk result indicates "
                           "potentially suspicious activity and does not prove fraud.")
        elif proba >= self.thresholds["medium"]:
            level = "medium"
            explanation = ("The model scored this transaction as medium risk. Review the context before "
                           "treating it as routine.")
        else:
            level = "low"
            explanation = "The model scored this transaction as low risk."

        return Assessment(level, proba, explanation,
                          self._indicators(canonical, amount, sender_balance_before, feats), self.model_name)

    @staticmethod
    def _indicators(canonical, amount, balance, feats) -> list:
        out = []
        label = TYPE_LABELS[canonical]
        if canonical in ("TRANSFER", "CASH_OUT"):
            out.append(f"This is a {label}. In the training data, fraud only occurs in transfers and cash-outs.")
        else:
            out.append(f"This is a {label}. No fraud of this type occurs in the training data.")
        if feats["drains_full_balance"].iloc[0] == 1:
            out.append("The amount equals the sender's entire balance before the transaction.")
        elif balance > 0 and amount > balance:
            out.append("The amount is larger than the sender's balance before the transaction.")
        elif balance > 0 and amount >= 0.9 * balance:
            out.append("The amount is at least 90% of the sender's balance before the transaction.")
        if balance == 0:
            out.append("The sender's balance before the transaction is 0, so the balance pattern gives little signal.")
        return out
