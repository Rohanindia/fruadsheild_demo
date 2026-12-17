# Model selection

All five approaches were trained and tested under one protocol (see `comparison.md`):
the same 7 features built from the 4 fields the app sends, the same stratified
70/15/15 split (seed 42), the alert threshold tuned on the validation split only,
and every number measured once on the untouched test set (954,393 transactions,
1,232 fraud).

![Results](results.png)

## Decision: Random Forest (`paysim_rf_v1`)

| | Random Forest | Gradient Boosting | Logistic Regression | Rule baseline |
| :--- | ---: | ---: | ---: | ---: |
| Frauds caught | 1,227 | 1,224 | 1,219 | 1,204 |
| Frauds missed | 5 | 8 | 13 | 28 |
| False alarms | 0 | 0 | 1 | 0 |
| F1 | 0.9980 | 0.9967 | 0.9943 | 0.9885 |

Measured deployment checks for the Random Forest:

* Model file: 0.19 MB (`models/fraud_model.joblib`, joblib compress=3).
* One prediction inside Python, single thread: about 6 ms (median of 300).
* One `POST /predict` over HTTP on the same machine: about 14 ms median, 22 ms p95 (100 requests).
* Training time: about 2 minutes on 2 CPU cores.

Random Forest has the best recall and F1 with no false alarms, and it is small and fast
enough for a per-transaction API. The gap to Gradient Boosting is 3 transactions out of
1,232, so the two are practically equal; either is a defensible choice.

## Things to say honestly in the report and viva

* **Isolation Forest fails here** (missed 1,144 of 1,232). It looks for unusual
  transactions, but PaySim fraud is not unusual in these features: it is ordinary-looking
  transfers and cash-outs that send the whole balance. Unusual is not the same as fraud.
* **Accuracy is not a useful metric.** Predicting "not fraud" every time scores 99.87%.
* **The task is easy because PaySim is synthetic.** About 98% of frauds send the sender's
  exact full balance, which is why a one-line rule already catches 97.7%. Real bank or
  UPI data would score much lower.
* **Data leakage was avoided on purpose.** The after-transaction balances
  (`newbalanceOrig`, `newbalanceDest`) and destination balances were not used: the app
  cannot know them before a payment, and in PaySim they almost give the label away.
* **The 5 missed frauds all have a sender balance of 0**, like more than a million
  legitimate cash-outs, so these four input fields cannot separate them.
