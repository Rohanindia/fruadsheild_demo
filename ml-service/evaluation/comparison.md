# Model comparison (PaySim, test set)

Generated 2026-12-15T13:54:28+00:00 with scikit-learn 1.9.1.
Test set: 954,393 transactions, 1,232 fraud.

Protocol: Same 7 features built from the 4 API fields; stratified 70/15/15 split, seed 42; threshold = best F1 on validation (rule baseline is fixed); all metrics on test.

| Model | Precision | Recall | F1 | False-positive rate | PR-AUC | TP | FP | FN | Train (s) | Latency (ms) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Rule-based baseline | 1.0000 | 0.9773 | 0.9885 | 0.00e+00 | 0.9773 | 1204 | 0 | 28 | 0.0 | 0.188 |
| Logistic Regression | 0.9992 | 0.9894 | 0.9943 | 1.05e-06 | 0.9958 | 1219 | 1 | 13 | 7.8 | 2.86 |
| Random Forest | 1.0000 | 0.9959 | 0.9980 | 0.00e+00 | 0.9959 | 1227 | 0 | 5 | 112.7 | 24.652 |
| Isolation Forest | 0.1032 | 0.0714 | 0.0844 | 8.03e-04 | 0.0293 | 88 | 765 | 1144 | 4.9 | 11.113 |
| Gradient Boosting (HGB) | 1.0000 | 0.9935 | 0.9967 | 0.00e+00 | 0.9960 | 1224 | 0 | 8 | 25.3 | 4.166 |
