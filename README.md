# FraudShield

**FraudShield** is an Android-first digital transaction risk assessment and fraud detection application built as an MCA minor project using Flutter, Java Spring Boot, PostgreSQL, and a Python machine-learning service trained on the PaySim dataset.

## Honest Scope

FraudShield analyses **uploaded, historical, or simulated transaction records** that the user enters. It **does not** connect to real bank or UPI accounts, **does not** intercept or block live payments, and any risk levels or scores shown by the app are **risk indications, not proof of fraud**. The model is trained on **synthetic** PaySim data; results on real financial data would be lower.

---

## Architecture

```
Flutter Android app ──REST + JWT──▶ Spring Boot backend ──HTTP──▶ Python ML service (FastAPI)
                                         │                              │
                                     PostgreSQL                 Random Forest (paysim_rf_v1)
```

| Component | Folder | Status |
| :--- | :--- | :--- |
| **Flutter app** | [`lib/`](lib/), [`test/`](test/) | Connected to the backend (login, risk check, history, alerts, analytics, profile) with a blue fintech UI and an **Admin console** for ADMIN accounts. Offline demo mode kept (`--dart-define=DEMO_MODE=true`). |
| **Spring Boot backend** | [`backend/`](backend/) | Auth (JWT), risk assessment through the ML service, transactions, profile update, roles, `/api/admin/*`. |
| **Python ML service** | [`ml-service/`](ml-service/) | 5 approaches compared (rule, Logistic Regression, Random Forest, Isolation Forest, Gradient Boosting); Random Forest deployed. See [`ml-service/evaluation/MODEL_SELECTION.md`](ml-service/evaluation/MODEL_SELECTION.md). |

### Model results (PaySim test set: 954,393 transactions, 1,232 fraud)

| Model | Frauds caught | Missed | False alarms | F1 |
| :--- | ---: | ---: | ---: | ---: |
| **Random Forest (deployed)** | 1,227 | 5 | 0 | 0.9980 |
| Gradient Boosting | 1,224 | 8 | 0 | 0.9967 |
| Logistic Regression | 1,219 | 13 | 1 | 0.9943 |
| Rule baseline (transfer/cash-out of the full balance) | 1,204 | 28 | 0 | 0.9885 |
| Isolation Forest | 88 | 1,144 | 765 | 0.0844 |

---

## Run everything on one laptop

Start the three parts in this order, each in its own terminal.

### 1. ML service (port 8000)

```bash
cd ml-service
python -m venv .venv
.venv\Scripts\activate            # Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
uvicorn app:app --host 0.0.0.0 --port 8000
```

### 2. Backend (port 8080)

Set up PostgreSQL and the environment variables as in [backend/README.md](backend/README.md). To make yourself an admin, also set `FRAUDSHIELD_ADMIN_EMAILS` to your email before registering.

```bash
cd backend
mvn test
mvn spring-boot:run
```

### 3. Flutter app

```bash
flutter pub get
flutter test
flutter run                                                       # Android emulator: backend at 10.0.2.2:8080
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080   # real phone: use your laptop's Wi-Fi IP
flutter run --dart-define=DEMO_MODE=true                          # offline demo with sample data
```

On a real phone, the phone and laptop must be on the same Wi-Fi network, and Windows Firewall must allow inbound port 8080 for Java.

### Build the APK

```bash
flutter build apk --release --dart-define=API_BASE_URL=http://<laptop-ip>:8080
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. The backend address is fixed at build time, so rebuild if the laptop's IP changes. An offline demo APK that needs no backend: `flutter build apk --release --dart-define=DEMO_MODE=true`.

---

## Documentation
- [Backend setup, environment variables, admin role](backend/README.md)
- [ML service, experiments and reproduction](ml-service/README.md)
- [Model selection and honest limitations](ml-service/evaluation/MODEL_SELECTION.md)
- [REST API contract](docs/API_CONTRACT.md)
- [Development progress log](PROGRESS.md)
