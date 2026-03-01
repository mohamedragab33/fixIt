-- ============================================================
-- Marketplace DB — Initial Schema
-- Runs automatically on first docker-compose up
--
-- Tables created here match exactly what our JPA entities expect.
-- PostGIS extension is enabled by the postgis/postgis base image,
-- but we explicitly enable it here to be safe.
-- ============================================================

-- Enable PostGIS spatial extension
CREATE EXTENSION IF NOT EXISTS postgis;

-- ─────────────────────────────────────────────────────────────
-- TABLE: app_user
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS app_user (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            VARCHAR(100) NOT NULL,
    email           VARCHAR(255) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    role            VARCHAR(20)  NOT NULL,              -- 'CLIENT' or 'WORKER'
    profession      VARCHAR(30),                        -- Only for WORKER role
    location        geometry(Point, 4326),              -- GPS coordinates (lon, lat)
    wallet_balance  NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    is_available    BOOLEAN        NOT NULL DEFAULT false
);

-- ─────────────────────────────────────────────────────────────
-- TABLE: job_request
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS job_request (
    id                  UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    client_id           UUID         NOT NULL REFERENCES app_user(id),
    category            VARCHAR(30)  NOT NULL,
    description         VARCHAR(1000) NOT NULL,
    location            geometry(Point, 4326) NOT NULL,
    address_label       VARCHAR(250),
    proposed_price      NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    status              VARCHAR(20)  NOT NULL DEFAULT 'OPEN',
    accepted_worker_id  UUID         REFERENCES app_user(id),
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    expires_at          TIMESTAMPTZ
);

-- ─────────────────────────────────────────────────────────────
-- TABLE: bid
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS bid (
    id              UUID          PRIMARY KEY DEFAULT gen_random_uuid(),
    job_request_id  UUID          NOT NULL REFERENCES job_request(id) ON DELETE CASCADE,
    worker_id       UUID          NOT NULL REFERENCES app_user(id),
    amount          NUMERIC(10,2) NOT NULL,
    message         VARCHAR(500),
    status          VARCHAR(20)   NOT NULL DEFAULT 'PENDING',
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT uq_bid_job_worker UNIQUE (job_request_id, worker_id)
);

-- ─────────────────────────────────────────────────────────────
-- INDEXES
-- ─────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_worker_location        ON app_user USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_worker_category_avail  ON app_user(profession, is_available) WHERE role = 'WORKER';
CREATE INDEX IF NOT EXISTS idx_job_location           ON job_request USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_job_status_category    ON job_request(status, category);
CREATE INDEX IF NOT EXISTS idx_job_client_id          ON job_request(client_id);
CREATE INDEX IF NOT EXISTS idx_bid_job_request_id     ON bid(job_request_id);
CREATE INDEX IF NOT EXISTS idx_bid_worker_id          ON bid(worker_id);
CREATE INDEX IF NOT EXISTS idx_bid_status             ON bid(status);

-- ─────────────────────────────────────────────────────────────
-- TEST USERS
--
-- ┌──────────────────────────────────────────────────────────┐
-- │  CLIENT                                                  │
-- │  Email    : client@fixit.com                             │
-- │  Password : password123                                  │
-- │  Role     : CLIENT                                       │
-- │  Wallet   : 0.00 EGP                                     │
-- ├──────────────────────────────────────────────────────────┤
-- │  WORKER (Employee)                                       │
-- │  Email    : worker@fixit.com                             │
-- │  Password : password123                                  │
-- │  Role     : WORKER                                       │
-- │  Profession: PLUMBER                                     │
-- │  Wallet   : 100.00 EGP  (covers lead fees)               │
-- │  Available: true        (shows up in geo-search)         │
-- │  Location : Cairo city center (31.2357, 30.0444)         │
-- └──────────────────────────────────────────────────────────┘
--
-- BCrypt-12 hash for "password123":
-- $2a$12$6eMfZFJQIGlrwXr5Ry.HQelmIFdBMlSHOh7emhVi5gHZ4lk5TDEGO
-- ─────────────────────────────────────────────────────────────
INSERT INTO app_user (id, name, email, password_hash, role, profession, location, wallet_balance, is_available)
VALUES
    (
        'c1000000-0000-0000-0000-000000000001',
        'Test Client',
        'client@fixit.com',
        '$2a$12$6eMfZFJQIGlrwXr5Ry.HQelmIFdBMlSHOh7emhVi5gHZ4lk5TDEGO',
        'CLIENT',
        NULL,
        NULL,
        0.00,
        false
    ),
    (
        'c2000000-0000-0000-0000-000000000002',
        'Test Worker',
        'worker@fixit.com',
        '$2a$12$6eMfZFJQIGlrwXr5Ry.HQelmIFdBMlSHOh7emhVi5gHZ4lk5TDEGO',
        'WORKER',
        'PLUMBER',
        -- Cairo city center — within the default 5 km search radius of any Cairo job
        ST_SetSRID(ST_MakePoint(31.2357, 30.0444), 4326),
        100.00,
        true
    )
ON CONFLICT (email) DO NOTHING;
