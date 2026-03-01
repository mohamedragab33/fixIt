-- ============================================================
-- Schema Alignment Migration
-- Adds columns to existing init.sql tables that our JPA
-- entities now reference. Safe to run multiple times if needed
-- (uses ADD COLUMN IF NOT EXISTS).
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- TABLE: app_user
-- Existing: id, name, email, password_hash, role, profession, location
-- Adding:   wallet_balance, is_available
-- ─────────────────────────────────────────────────────────────
ALTER TABLE app_user
    ADD COLUMN IF NOT EXISTS wallet_balance NUMERIC(10, 2)  NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS is_available   BOOLEAN         NOT NULL DEFAULT false;

-- ─────────────────────────────────────────────────────────────
-- TABLE: job_request
-- Existing: id, client_id, category, description, status, location
-- Adding:   proposed_price, address_label, accepted_worker_id, created_at, expires_at
-- ─────────────────────────────────────────────────────────────
ALTER TABLE job_request
    ADD COLUMN IF NOT EXISTS proposed_price      NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS address_label       VARCHAR(250),
    ADD COLUMN IF NOT EXISTS accepted_worker_id  UUID REFERENCES app_user(id),
    ADD COLUMN IF NOT EXISTS created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    ADD COLUMN IF NOT EXISTS expires_at          TIMESTAMPTZ;

-- ─────────────────────────────────────────────────────────────
-- TABLE: bid
-- Existing: id, job_request_id, worker_id, amount, status
-- Adding:   message, created_at
-- ─────────────────────────────────────────────────────────────
ALTER TABLE bid
    ADD COLUMN IF NOT EXISTS message     VARCHAR(500),
    ADD COLUMN IF NOT EXISTS created_at  TIMESTAMPTZ NOT NULL DEFAULT now();

-- ─────────────────────────────────────────────────────────────
-- UNIQUE CONSTRAINT: One bid per worker per job
-- Mirrors @UniqueConstraint on the Bid entity.
-- ─────────────────────────────────────────────────────────────
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'uq_bid_job_worker'
    ) THEN
        ALTER TABLE bid
            ADD CONSTRAINT uq_bid_job_worker UNIQUE (job_request_id, worker_id);
    END IF;
END $$;

-- ─────────────────────────────────────────────────────────────
-- INDEXES for query performance
-- ─────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_job_status_category    ON job_request(status, category);
CREATE INDEX IF NOT EXISTS idx_job_client_id          ON job_request(client_id);
CREATE INDEX IF NOT EXISTS idx_bid_job_request_id     ON bid(job_request_id);
CREATE INDEX IF NOT EXISTS idx_bid_worker_id          ON bid(worker_id);
CREATE INDEX IF NOT EXISTS idx_bid_status             ON bid(status);
CREATE INDEX IF NOT EXISTS idx_worker_category_avail  ON app_user(profession, is_available) WHERE role = 'WORKER';
