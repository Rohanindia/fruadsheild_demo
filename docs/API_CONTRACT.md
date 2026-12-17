# FraudShield REST API Contract

This document defines the HTTP JSON contract between the **Flutter mobile app**, the **Java Spring Boot REST backend**, and the downstream **Python ML risk service**.

* **Base URL (Local Dev):** `http://localhost:8080` (`http://10.0.2.2:8080` from Android Emulator)
* **Content-Type:** `application/json`
* **Provisional Feature Notice:** Fields marked **`(provisional)`** depend on the final trained PaySim machine-learning feature pipeline (Phase 5) and may be adjusted after model training and evaluation.

---

## Changes in v3 (ML integration and admin module)

* `POST /api/risk/assess` is now scored by the Python ML service (`modelName` e.g. `paysim_rf_v1`) and returns `riskScore`, the model's fraud probability (0–1). It is `null` when the backend runs with `FRAUDSHIELD_ML_MODE=stub`.
* `GET /api/transactions/{id}` also returns `riskScore`.
* Login `user`, `GET /api/users/me` and `PUT /api/users/me` include `role` (`USER` or `ADMIN`).
* New `PUT /api/users/me` updates `fullName` and `mobile`.
* New ADMIN-only endpoints under `/api/admin` (section 8). Other users get `403`.

## Changes Since v1

* Removed `saveToHistory` from `POST /api/risk/assess` — every risk assessment is now automatically saved by the backend.
* Renamed `savedTransaction` to `transaction` in the `POST /api/risk/assess` response alongside the assessment fields (`level`, `explanation`, `indicators`, `modelName`, `evaluatedAt`).
* Documented a separate `TransactionDetail` response schema for `GET /api/transactions/{id}` (a matching `TransactionDetail` Dart class will be added when connecting the API).
* Marked `explanation` and `indicators` explicitly as **optional** across assessment and detail responses because they depend on the final ML model.
* Added `500 Internal Server Error` to every endpoint and clarified that `503 Service Unavailable` indicates the Python ML service is unavailable.
* Updated `POST /api/auth/logout` from `200 OK` JSON to `204 No Content` (empty body) and documented the stateless JWT limitation (client discards the token; no token blacklist yet).
* Added `GET /api/users/me` (`200 OK` with `id`, `fullName`, `email`, `mobile`) for verifying authenticated JWT requests.
* Standardized user name fields to `fullName` across `/api/auth/register`, `/api/auth/login`, and `/api/users/me`, and unified `modelName` on `GET /api/transactions/{id}`.

---

## Security & Logging Rules

1. **Passwords & OTPs:** No passwords or OTPs are ever logged or stored in plain text. Passwords received by `/api/auth/register` and `/api/auth/login` must be hashed with BCrypt/Argon2 on the backend, never echoed in API responses, and never printed in application or server logs. *(OTP verification is out of scope for this project.)*
2. **Authentication Header:** All protected endpoints require:
   ```http
   Authorization: Bearer <jwt>
   ```
3. **Scope Honesty:** FraudShield analyses uploaded, historical, or simulated transaction records. It does not connect to real bank or UPI accounts and does not block payments.

---

## Standard Error Format

All `4xx` and `5xx` responses use a consistent JSON error payload:

```json
{
  "timestamp": "2026-12-12T13:30:00Z",
  "status": 400,
  "error": "Bad Request",
  "message": "Validation failed for one or more fields.",
  "path": "/api/auth/register",
  "fieldErrors": {
    "email": "Must be a valid email address."
  }
}
```

---

## 1. Register User

* **Method & Path:** `POST /api/auth/register`
* **Auth:** Public (no `Authorization` header)

### Request JSON
```json
{
  "fullName": "Aarav Sharma",
  "email": "aarav.sharma@example.com",
  "mobile": "+91 9876543210",
  "password": "StrongPassword123"
}
```
> *Security note:* `password` is validated, hashed immediately, and never stored or logged in plain text.

### Response JSON (`201 Created`)
```json
{
  "id": "USR-1001",
  "fullName": "Aarav Sharma",
  "email": "aarav.sharma@example.com",
  "mobile": "+91 9876543210",
  "createdAt": "2026-12-12T13:30:00Z"
}
```

### Error Responses
* `400 Bad Request` — Invalid fullName, email, mobile, or password under 8 characters.
* `409 Conflict` — An account with this email already exists.
* `500 Internal Server Error` — Unexpected server or database error.

---

## 2. Login (Returns JWT)

* **Method & Path:** `POST /api/auth/login`
* **Auth:** Public (no `Authorization` header)

### Request JSON
```json
{
  "email": "aarav.sharma@example.com",
  "password": "StrongPassword123"
}
```
> *Security note:* `password` is verified against the stored hash and never logged or stored in plain text.

### Response JSON (`200 OK`)
```json
{
  "accessToken": "<jwt-token>",
  "tokenType": "Bearer",
  "expiresInSeconds": 3600,
  "user": {
    "id": "USR-1001",
    "fullName": "Aarav Sharma",
    "email": "aarav.sharma@example.com",
    "mobile": "+91 9876543210"
  }
}
```

### Error Responses
* `400 Bad Request` — Missing or malformed email/password.
* `401 Unauthorized` — Invalid email or password.
* `500 Internal Server Error` — Unexpected server or database error.

---

## 3. Logout

* **Method & Path:** `POST /api/auth/logout`
* **Headers:**
  ```http
  Authorization: Bearer <jwt>
  ```

### Request JSON
None (empty body).

### Response (`204 No Content`)
Empty body.

> **Stateless JWT Limitation:** FraudShield does not maintain a server-side token blacklist yet. Calling `/api/auth/logout` tells the client app to discard its stored token locally; the issued JWT itself remains technically valid until its 1-hour expiry (`expiresInSeconds: 3600`).

### Error Responses
* `401 Unauthorized` — Missing, expired, or invalid JWT.
* `500 Internal Server Error` — Unexpected server error.

---

## 3A. Get Current User

* **Method & Path:** `GET /api/users/me`
* **Headers:**
  ```http
  Authorization: Bearer <jwt>
  ```

### Request JSON
None.

### Response JSON (`200 OK`)
```json
{
  "id": "USR-1001",
  "fullName": "Aarav Sharma",
  "email": "aarav.sharma@example.com",
  "mobile": "+91 9876543210"
}
```

### Error Responses
* `401 Unauthorized` — Missing, expired, or invalid JWT.
* `404 Not Found` — User record no longer exists.
* `500 Internal Server Error` — Unexpected server or database error.

---

## 4. List Transactions

* **Method & Path:** `GET /api/transactions`
* **Headers:**
  ```http
  Authorization: Bearer <jwt>
  ```
* **Optional Query Parameters:**
  * `riskLevel`: `low` | `medium` | `high`
  * `search`: substring match against `id` or `type`

### Request JSON
None.

### Response JSON (`200 OK`)
Matches the Flutter `Transaction` model (`id`, `type`, `amount`, `dateTime`, `riskLevel`, `reviewed`):

```json
{
  "transactions": [
    {
      "id": "TXN-1002",
      "type": "transfer",
      "amount": 48500.00,
      "dateTime": "2026-12-12T08:20:00Z",
      "riskLevel": "high",
      "reviewed": false
    },
    {
      "id": "TXN-1001",
      "type": "payment",
      "amount": 1450.00,
      "dateTime": "2026-12-12T09:45:00Z",
      "riskLevel": "low",
      "reviewed": false
    }
  ]
}
```

### Error Responses
* `400 Bad Request` — Invalid `riskLevel` query parameter.
* `401 Unauthorized` — Missing, expired, or invalid JWT.
* `500 Internal Server Error` — Unexpected server or database error.

---

## 5. Get One Transaction (`TransactionDetail`)

Returns a **`TransactionDetail`** payload combining the `Transaction` fields with optional model explanation metadata. *(Note: A matching `TransactionDetail` Dart class will be added to the Flutter app when we connect the API.)*

* **Method & Path:** `GET /api/transactions/{id}`
* **Headers:**
  ```http
  Authorization: Bearer <jwt>
  ```

### Request JSON
None.

### Response JSON (`200 OK`) — `TransactionDetail`
```json
{
  "id": "TXN-1002",
  "type": "transfer",
  "amount": 48500.00,
  "dateTime": "2026-12-12T08:20:00Z",
  "riskLevel": "high",
  "reviewed": false,
  "explanation": "Potentially suspicious activity based on evaluated transaction attributes. Does not prove fraud.",
  "indicators": [
    "Transfer amount is higher than baseline records.",
    "Hour of day falls outside typical daytime range."
  ],
  "modelName": "demo-stub"
}
```

| Field | Type | Required | Status |
| :--- | :--- | :--- | :--- |
| `id`, `type`, `amount`, `dateTime`, `riskLevel`, `reviewed` | `Transaction` fields | Yes | standard |
| `explanation` | string \| null | **Optional** | **provisional** (depends on final model) |
| `indicators` | string[] \| null | **Optional** | **provisional** (depends on final model) |
| `modelName` | string | Yes | **provisional** (shows `"demo-stub"` before ML) |

### Error Responses
* `401 Unauthorized` — Missing, expired, or invalid JWT.
* `404 Not Found` — No transaction exists with `{id}` for the authenticated user.
* `500 Internal Server Error` — Unexpected server or database error.

---

## 6. Set Transaction Reviewed

* **Method & Path:** `PATCH /api/transactions/{id}/review`
* **Headers:**
  ```http
  Authorization: Bearer <jwt>
  ```

### Request JSON
```json
{
  "reviewed": true
}
```

### Response JSON (`200 OK`)
```json
{
  "id": "TXN-1002",
  "type": "transfer",
  "amount": 48500.00,
  "dateTime": "2026-12-12T08:20:00Z",
  "riskLevel": "high",
  "reviewed": true
}
```

### Error Responses
* `400 Bad Request` — Missing or non-boolean `reviewed` field.
* `401 Unauthorized` — Missing, expired, or invalid JWT.
* `404 Not Found` — No transaction exists with `{id}` for the authenticated user.
* `500 Internal Server Error` — Unexpected server or database error.

---

## 7. Assess Transaction Risk

Spring Boot validates the request, forwards feature fields to the Python ML service, **saves every assessed transaction automatically in PostgreSQL**, and returns both the assessment and the saved `transaction` record.

* **Method & Path:** `POST /api/risk/assess`
* **Headers:**
  ```http
  Authorization: Bearer <jwt>
  ```

### Request JSON
All feature fields below are **`provisional`** until PaySim feature selection and model training are completed:

```json
{
  "type": "transfer",
  "amount": 35000.00,
  "hourOfDay": 23,
  "senderBalanceBefore": 40000.00
}
```

| Field | Type | Constraints | Status |
| :--- | :--- | :--- | :--- |
| `type` | string | `payment` \| `transfer` \| `cashOut` \| `cashIn` \| `debit` | **provisional** |
| `amount` | number | `> 0` | **provisional** |
| `hourOfDay` | integer | `0` to `23` | **provisional** |
| `senderBalanceBefore` | number | `>= 0` | **provisional** |

### Response JSON (`200 OK`)
```json
{
  "level": "high",
  "explanation": "Evaluated as high risk. A high-risk result indicates potentially suspicious activity and does not prove fraud.",
  "indicators": [
    "Large transfer amount relative to baseline patterns.",
    "Late-night transaction hour (23:00)."
  ],
  "modelName": "random_forest_v1",
  "evaluatedAt": "2026-12-12T13:35:00Z",
  "transaction": {
    "id": "TXN-2001",
    "type": "transfer",
    "amount": 35000.00,
    "dateTime": "2026-12-12T23:00:00Z",
    "riskLevel": "high",
    "reviewed": false
  }
}
```

| Field | Type | Required | Status |
| :--- | :--- | :--- | :--- |
| `level` | string (`low` \| `medium` \| `high`) | Yes | standard |
| `explanation` | string \| null | **Optional** | **provisional** (depends on final model) |
| `indicators` | string[] \| null | **Optional** | **provisional** (depends on final model) |
| `modelName` | string | Yes | **provisional** |
| `evaluatedAt` | ISO-8601 string | Yes | **provisional** |
| `transaction` | `Transaction` object | Yes | standard (always saved by backend) |

### Error Responses
* `400 Bad Request` — Invalid transaction type, `amount <= 0`, `hourOfDay` outside `0–23`, or `senderBalanceBefore < 0`.
* `401 Unauthorized` — Missing, expired, or invalid JWT.
* `500 Internal Server Error` — Unexpected backend or database error while saving the assessment.
* `503 Service Unavailable` — The Python ML risk prediction service is unavailable or timed out.

---

## 7A. Update Current User

* **Method & Path:** `PUT /api/users/me`
* **Headers:** `Authorization: Bearer <jwt>`

### Request JSON
```json
{ "fullName": "Priya Nair", "mobile": "+91 9123456789" }
```

### Response JSON (`200 OK`)
```json
{ "id": "USR-1001", "fullName": "Priya Nair", "email": "priya@example.com", "mobile": "+91 9123456789", "role": "USER" }
```

### Error Responses
* `400 Bad Request` — name under 2 characters, or mobile not an optional country code plus 10 digits.
* `401 Unauthorized` — Missing, expired, or invalid JWT.

---

## 8. Admin Endpoints (ADMIN role only)

All require `Authorization: Bearer <jwt>` of an ADMIN account; other accounts receive `403 Forbidden`.

| Method & Path | Purpose |
| :--- | :--- |
| `GET /api/admin/stats` | Totals across all users: users, transactions, counts per risk level, unreviewed high-risk, high-risk rate, counts per type, last 7 days |
| `GET /api/admin/transactions?riskLevel=&reviewed=&search=` | All users' transactions, newest first, with owner (`userId`, `userName`, `userEmail`), `riskScore` and `modelName`. Max 500 rows |
| `PATCH /api/admin/transactions/{id}/review` | Body `{"reviewed": true}`. Marks any user's transaction reviewed |
| `GET /api/admin/users` | Every account with `role`, `transactionCount`, `highRiskCount` |
| `GET /api/admin/model` | The live model's name, algorithm, thresholds and test-set metrics (from the ML service's `/model/info`) |

### `GET /api/admin/stats` response (`200 OK`)
```json
{
  "totalUsers": 12,
  "totalTransactions": 340,
  "lowRisk": 301,
  "mediumRisk": 9,
  "highRisk": 30,
  "unreviewedHighRisk": 4,
  "highRiskRate": 0.0882,
  "byType": { "payment": 120, "transfer": 80, "cashOut": 90, "cashIn": 40, "debit": 10 },
  "last7Days": [ { "date": "2026-12-09", "total": 41, "highRisk": 3 } ],
  "generatedAt": "2026-12-15T10:00:00Z"
}
```

---

## 9. Python ML Service (called by the backend, not by the app)

* `POST http://<ml-host>:8000/predict` with `{"type","amount","hourOfDay","senderBalanceBefore"}` →
  `{"level","probability","explanation","indicators","modelName","latencyMs"}`
* `GET /health`, `GET /model/info`
* Any error, timeout (5 s) or unreachable service makes `POST /api/risk/assess` answer `503` without saving.

