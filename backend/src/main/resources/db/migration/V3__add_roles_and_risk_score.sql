-- Phase 5/6: user roles for the admin module, and the ML model's fraud probability per transaction.
ALTER TABLE users ADD COLUMN role VARCHAR(10) DEFAULT 'USER' NOT NULL;
ALTER TABLE users ADD CONSTRAINT chk_users_role CHECK (role IN ('USER', 'ADMIN'));

-- Probability (0..1) returned by the Python ML service; NULL for demo-stub assessments.
ALTER TABLE transactions ADD COLUMN risk_score NUMERIC(9, 6);

CREATE INDEX idx_transactions_risk_level ON transactions (risk_level, reviewed);
CREATE INDEX idx_transactions_created_at ON transactions (created_at DESC);
