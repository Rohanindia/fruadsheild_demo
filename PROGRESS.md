# FraudShield Development Progress Summary

## Design System & Folder Structure
- **Palette (`lib/theme/app_colors.dart`):** Navy Primary (`#0B1F3A`), Navy Secondary (`#16355E`), White, Subtle Blue Background (`#F2F6FC`), Safe Green, Warning Amber, Fraud Red.
- **Structure (`lib/`):** `models/`, `providers/`, `screens/{auth,main,dashboard,transactions,risk_check,alerts,profile,analytics}/`, `services/`, `theme/`, `utils/`, `widgets/`, `docs/API_CONTRACT.md`, plus `app.dart` and `main.dart`.
- **Dependencies:** `provider: ^6.1.6`, `fl_chart: ^1.3.2`.
- **Audit Fixes Completed:**
  - Set Android app label to `"FraudShield"` in `android/app/src/main/AndroidManifest.xml`.
  - Updated Profile `"Linked accounts"` SnackBar to clarify FraudShield never connects to real bank or UPI accounts.
  - Removed `"OTP"` mention from `RegistrationScreen` disclaimer.
  - Deleted unused `lib/screens/profile/profile_placeholder_screen.dart` and removed unused `cupertino_icons` dependency.
  - Updated `SecurityScoreCard` ring text from `"92%"` to `"92 / 100"`.
  - Updated `docs/API_CONTRACT.md` (v2: auto-save on assess, `transaction` response field, `TransactionDetail` schema, optional `explanation`/`indicators`, `500` & `503` responses).

## Screen & Architecture Progress

### Phase 1: Authentication (OTP Out of Scope)
- [x] **Splash**, **Onboarding**, **Login (Mock UI)**, **Registration (Mock UI)**

### Phase 2–3: Main App Screens & State Management
- [x] **MainShell** (`lib/screens/main/main_shell.dart` — 5 tabs + live Alerts badge)
- [x] **Home Dashboard** (`lib/screens/dashboard/dashboard_screen.dart`)
- [x] **Transaction History** & **Transaction Details**
- [x] **Alerts** (`lib/screens/alerts/alerts_screen.dart`)
- [x] **Check Risk** & **Risk Result**
- [x] **Profile & Settings** (`lib/screens/profile/profile_screen.dart`)
- [x] **Analytics** (`lib/screens/analytics/analytics_screen.dart`)

### UI Phase Wrap-Up & Backend Preparation
- [x] **Repository Layer:** `TransactionRepository` (`lib/services/transaction_repository.dart`) and `DemoTransactionRepository` (`lib/services/demo_transaction_repository.dart`)
- [x] **Loading / Error / Retry States:** `TransactionStatus` (`loading`, `ready`, `error`) in `TransactionProvider` + `TransactionStateGate`
- [x] **REST API Contract:** [docs/API_CONTRACT.md](docs/API_CONTRACT.md)

### Phase 4: Java Spring Boot Backend & PostgreSQL
- [x] **Backend Step 1 (`backend/`):** Maven project (`Spring Boot 3.4.5`, Java 17), Flyway `V1__create_users_table.sql`, `User` entity/repository, DTOs, `AuthService` (BCrypt), `GlobalExceptionHandler`, `SecurityConfig`, `GET /api/health`, `POST /api/auth/register`, `backend/README.md`
- [x] **Backend Step 2 (`backend/`):** JJWT `0.12.6` (`jjwt-api`, `jjwt-impl`, `jjwt-jackson`), `JwtService` (HS256, 1h expiry, `FRAUDSHIELD_JWT_SECRET`), `JwtAuthenticationFilter`, `RestAuthenticationEntryPoint` (`401` JSON), `RestAccessDeniedHandler` (`403` JSON), `POST /api/auth/login` (dummy-hash timing check + generic `401`), `POST /api/auth/logout` (`204`), `GET /api/users/me`
- [x] **Backend Step 3 (`backend/`):** Standardized `fullName` everywhere; added Flyway `V2__create_transactions_table.sql`, `Transaction` entity/repository, `RiskPredictionClient` + `StubRiskPredictionClient` (`modelName = "demo-stub"`), `POST /api/risk/assess`, `GET /api/transactions`, `GET /api/transactions/{id}`, `PATCH`/`PUT /api/transactions/{id}/review`, IDOR `404` ownership checks, and `503` handling

### Phase 5: PaySim dataset + Python ML models (`ml-service/`)
- [x] Features restricted to the 4 fields the app sends (no after-transaction balances, to avoid leakage)
- [x] One protocol for all approaches: stratified 70/15/15 split (seed 42), thresholds tuned on validation, metrics on test
- [x] Compared rule baseline, Logistic Regression, Random Forest, Isolation Forest, Gradient Boosting (`evaluation/comparison.md`, `results.png`)
- [x] Deployed Random Forest `paysim_rf_v1`: 1,227 / 1,232 frauds caught, 0 false alarms, 0.19 MB, ~14 ms per HTTP request
- [x] FastAPI service: `/health`, `/predict`, `/model/info` (6 / 6 pytest tests passing)

### Phase 6: End-to-end integration
- [x] Backend `HttpRiskPredictionClient` (timeouts, 503 on any ML failure); `demo-stub` kept behind `FRAUDSHIELD_ML_MODE=stub` for tests
- [x] Flyway `V3`: `users.role`, `transactions.risk_score`; `riskScore` returned by assess and detail
- [x] `PUT /api/users/me`; roles via `FRAUDSHIELD_ADMIN_EMAILS`
- [x] Admin API: `/api/admin/stats`, `/transactions`, `/transactions/{id}/review`, `/users`, `/model`
- [x] New backend tests: `AdminControllerTest`, `HttpRiskPredictionClientTest`, `UserProfileControllerTest`
- [x] Flutter API layer (`lib/services/api/`), JWT kept in SharedPreferences, session restore on launch
- [x] Live dashboard (security score computed from the user's own transactions), model explanation and probability on result and detail screens
- [x] Admin console in the app: overview with charts, review queue across users, users, model metrics
- [x] Blue fintech UI theme; demo mode (`DEMO_MODE=true`) keeps every sample-data label
- [x] New Flutter tests: `test/api_layer_test.dart`

### Phase 7: Final testing & release APK
- [ ] Run `flutter test`, `mvn test` on the development laptop and fix anything they report
- [ ] End-to-end run: ML service + backend + app on an emulator and a real phone
- [ ] `flutter build apk --release --dart-define=API_BASE_URL=...`

## Latest Verification (Phase 5–6, 15 Dec 2026)
- `ml-service`: `pytest` **6 / 6 passed**; live `/predict` checked with uvicorn.
- Java: every source file parses; all unresolved names are Spring/JUnit library classes (Maven Central was not reachable in the build sandbox, so `mvn test` still has to be run locally).
- Dart: the Flutter SDK was not available in the build sandbox, so `flutter analyze` / `flutter test` still have to be run locally.

## Earlier Verification (Phase 4)
- `flutter analyze`: **No issues found!**
- `flutter test`: **57 / 57 tests passed**
- `mvn test` (`backend/`): **35 / 35 tests passed** (`AuthAndHealthControllerTest`: 10, `RiskAndTransactionControllerTest`: 5, `RiskPredictionFailureControllerTest`: 1, `JwtServiceTest`: 5, `AuthServiceTest`: 5, `StubRiskPredictionClientTest`: 4, `TransactionServiceTest`: 5)

## Integration Notes
- Flutter risk result screen will change from Save to history to View in history when the API is connected
