"""Feature engineering shared by training and prediction (must stay identical in both)."""
import numpy as np
import pandas as pd

# PaySim type names -> integer codes (also accepts the app's API spellings)
TYPE_CODES = {"CASH_IN": 0, "CASH_OUT": 1, "DEBIT": 2, "PAYMENT": 3, "TRANSFER": 4}
API_TYPE_ALIASES = {
    "payment": "PAYMENT", "transfer": "TRANSFER", "cashout": "CASH_OUT",
    "cash_out": "CASH_OUT", "cashin": "CASH_IN", "cash_in": "CASH_IN", "debit": "DEBIT",
}

FEATURE_NAMES = [
    "type_code", "log_amount", "log_balance_before", "hour_of_day",
    "amount_to_balance_ratio", "drains_full_balance", "balance_is_zero",
]


def normalise_type(t: str) -> str:
    key = str(t).strip()
    if key.upper() in TYPE_CODES:
        return key.upper()
    alias = API_TYPE_ALIASES.get(key.lower().replace(" ", ""))
    if alias is None:
        raise ValueError(f"Unknown transaction type: {t!r}")
    return alias


def build_features(df: pd.DataFrame) -> pd.DataFrame:
    """df needs columns: type, amount, hourOfDay, senderBalanceBefore."""
    types = df["type"].astype(str).map(normalise_type)
    amount = df["amount"].astype("float64").to_numpy()
    bal = df["senderBalanceBefore"].astype("float64").to_numpy()

    ratio = np.where(bal > 0, amount / np.where(bal > 0, bal, 1.0), 100.0)
    return pd.DataFrame({
        "type_code": types.map(TYPE_CODES).astype("int8").to_numpy(),
        "log_amount": np.log1p(amount),
        "log_balance_before": np.log1p(bal),
        "hour_of_day": df["hourOfDay"].astype("int16").to_numpy(),
        "amount_to_balance_ratio": np.clip(ratio, 0, 100.0),
        "drains_full_balance": ((bal > 0) & np.isclose(amount, bal, rtol=0, atol=0.005)).astype("int8"),
        "balance_is_zero": (bal <= 0).astype("int8"),
    }, columns=FEATURE_NAMES)
