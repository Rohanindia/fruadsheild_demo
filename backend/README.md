# FraudShield Backend

Spring Boot 3.4 REST API (`com.fraudshield:backend`, Java 17, Maven) backed by PostgreSQL, Flyway migrations, stateless HS256 JWT authentication, and transaction risk assessment by the Python ML service (`ml-service/`).

> **Scope:** Auth (`register`, `login`, `logout`, `GET`/`PUT /api/users/me`), `POST /api/risk/assess` (calls the ML service, saves the result), `GET /api/transactions`, `GET /api/transactions/{id}`, `PATCH`/`PUT /api/transactions/{id}/review`, and the ADMIN-only `/api/admin/*` endpoints (stats, all-user review queue, users, live model metrics).

---

## 1. Create the PostgreSQL Database and User

Open `psql` as the `postgres` superuser and run these SQL commands (choose your own strong password — never commit or store it in Git):

```sql
CREATE USER fraudshield_app WITH PASSWORD '<YOUR_STRONG_PASSWORD>';
CREATE DATABASE fraudshield OWNER fraudshield_app;

\c fraudshield
GRANT ALL ON SCHEMA public TO fraudshield_app;
```

> Why `OWNER fraudshield_app` and `GRANT ALL ON SCHEMA public`? Starting with PostgreSQL 15, non-superusers do not have `CREATE` permission on the `public` schema by default. Flyway needs permission to create `flyway_schema_history` and the `users` table inside `public`.

---

## 2. Configure Environment Variables (Windows PowerShell)

The backend reads database credentials and the JWT signing secret from environment variables in `src/main/resources/application.properties`:

- `FRAUDSHIELD_DB_URL`
- `FRAUDSHIELD_DB_USER`
- `FRAUDSHIELD_DB_PASSWORD`
- `FRAUDSHIELD_JWT_SECRET` *(at least 32 characters; the application refuses to start if missing or shorter)*
- `FRAUDSHIELD_ML_URL` *(optional, default `http://localhost:8000`: where `ml-service` runs)*
- `FRAUDSHIELD_ML_MODE` *(optional, default `http`; set `stub` to use the transparent demo rules without Python)*
- `FRAUDSHIELD_ADMIN_EMAILS` *(optional, comma-separated: accounts registered with these emails get the ADMIN role)*

### Making an administrator

Either set `FRAUDSHIELD_ADMIN_EMAILS=you@example.com` **before** registering that account, or promote an existing account in `psql`:

```sql
UPDATE users SET role = 'ADMIN' WHERE email = 'you@example.com';
```

Log out and in again in the app afterwards: the role is read at login.

### Option A: Temporary for the current PowerShell window

```powershell
$env:FRAUDSHIELD_DB_URL = "jdbc:postgresql://localhost:5432/fraudshield"
$env:FRAUDSHIELD_DB_USER = "fraudshield_app"
$env:FRAUDSHIELD_DB_PASSWORD = "<YOUR_STRONG_PASSWORD>"

# Generate a cryptographically random 32-byte (44-char Base64) JWT secret:
$bytes = New-Object byte[] 32
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$env:FRAUDSHIELD_JWT_SECRET = [Convert]::ToBase64String($bytes)
```

### Option B: Persist across terminals (Windows User Environment Variables)

1. Press `Win + R`, run `sysdm.cpl`, open **Advanced -> Environment Variables**.
2. Under **User variables**, add `FRAUDSHIELD_DB_URL`, `FRAUDSHIELD_DB_USER`, `FRAUDSHIELD_DB_PASSWORD`, and `FRAUDSHIELD_JWT_SECRET` (generate your own random value; never reuse sample values or commit it).
3. Reopen your terminal so the new variables take effect.

---

## 3. Run Tests (Uses In-Memory H2)

Tests use `src/test/resources/application.properties` with an isolated in-memory H2 database running in PostgreSQL mode, so no PostgreSQL credentials are required to run `mvn test`:

```powershell
cd backend
mvn test
```

---

## 4. Start the Backend Server (Uses PostgreSQL)

Ensure the three `FRAUDSHIELD_DB_*` variables and `FRAUDSHIELD_JWT_SECRET` are set in your terminal, then run:

```powershell
cd backend
mvn spring-boot:run
```

On startup, Flyway runs the migrations in `src/main/resources/db/migration/` (V1 users, V2 transactions, V3 roles and `risk_score`), and Hibernate validates the schema (`spring.jpa.hibernate.ddl-auto=validate`).

Start the ML service first (see `ml-service/README.md`). If it is not running, `POST /api/risk/assess` answers **503** and nothing is saved.

---

## 5. Test the Endpoints

### Health Check

**PowerShell:**
```powershell
Invoke-RestMethod -Method Get -Uri "http://localhost:8080/api/health"
```

**curl:**
```bash
curl http://localhost:8080/api/health
```

Expected (`200 OK`):
```json
{"status":"UP"}
```

### Register User

**PowerShell:**
```powershell
$body = @{
    fullName = "Aarav Sharma"
    email    = "aarav.sharma@example.com"
    mobile   = "+91 9876543210"
    password = "StrongPassword123"
} | ConvertTo-Json

Invoke-RestMethod -Method Post `
    -Uri "http://localhost:8080/api/auth/register" `
    -ContentType "application/json" `
    -Body $body
```

**curl:**
```bash
curl -X POST http://localhost:8080/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"fullName":"Aarav Sharma","email":"aarav.sharma@example.com","mobile":"+91 9876543210","password":"StrongPassword123"}'
```

Expected (`201 Created`):
```json
{
  "id": "USR-1",
  "fullName": "Aarav Sharma",
  "email": "aarav.sharma@example.com",
  "mobile": "+91 9876543210",
  "createdAt": "2026-12-12T13:30:00Z"
}
```

### Login (Receive JWT)

**PowerShell:**
```powershell
$loginBody = @{
    email    = "aarav.sharma@example.com"
    password = "StrongPassword123"
} | ConvertTo-Json

$login = Invoke-RestMethod -Method Post `
    -Uri "http://localhost:8080/api/auth/login" `
    -ContentType "application/json" `
    -Body $loginBody

$token = $login.accessToken
```

### Get Current User (`GET /api/users/me`)

**PowerShell:**
```powershell
Invoke-RestMethod -Method Get `
    -Uri "http://localhost:8080/api/users/me" `
    -Headers @{ Authorization = "Bearer $token" }
```

### Logout (`POST /api/auth/logout`)

**PowerShell:**
```powershell
Invoke-RestMethod -Method Post `
    -Uri "http://localhost:8080/api/auth/logout" `
    -Headers @{ Authorization = "Bearer $token" }
```

Returns `204 No Content` with an empty body.

> **Documented Stateless JWT Limitation:** FraudShield does not currently store a server-side token blacklist. Logging out relies on the client app deleting its stored JWT; any copy of the token remains valid until its 1-hour expiration (`expiresInSeconds: 3600`).

### Assess Transaction Risk (`POST /api/risk/assess`)

```powershell
$assessBody = @{
    type                = "transfer"
    amount              = 35000.00
    hourOfDay           = 23
    senderBalanceBefore = 40000.00
} | ConvertTo-Json

Invoke-RestMethod -Method Post `
    -Uri "http://localhost:8080/api/risk/assess" `
    -Headers @{ Authorization = "Bearer $token" } `
    -ContentType "application/json" `
    -Body $assessBody
```

> Currently evaluated by `StubRiskPredictionClient` (`modelName = "demo-stub"`), not a trained machine-learning model. Every assessment is automatically saved to the `transactions` table for the authenticated user.

### List, Inspect & Mark Reviewed

```powershell
# List logged-in user's transactions (newest first)
Invoke-RestMethod -Method Get `
    -Uri "http://localhost:8080/api/transactions" `
    -Headers @{ Authorization = "Bearer $token" }

# Inspect one transaction (returns 404 for another user's ID)
Invoke-RestMethod -Method Get `
    -Uri "http://localhost:8080/api/transactions/TXN-1" `
    -Headers @{ Authorization = "Bearer $token" }

# Mark transaction as reviewed
Invoke-RestMethod -Method Patch `
    -Uri "http://localhost:8080/api/transactions/TXN-1/review" `
    -Headers @{ Authorization = "Bearer $token" } `
    -ContentType "application/json" `
    -Body '{"reviewed": true}'
```
