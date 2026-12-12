CREATE SEQUENCE live_job_reference_seq START WITH 1001;

CREATE TABLE live_job_categories (
    id          VARCHAR(64) PRIMARY KEY,
    name        VARCHAR(80) NOT NULL,
    sort_order  INTEGER NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO live_job_categories (id, name, sort_order) VALUES
    ('event-management', 'Event Management', 1),
    ('construction-labour', 'Construction & Labour', 2),
    ('agriculture-farm', 'Agriculture & Farm', 3),
    ('warehouse-loading', 'Warehouse & Loading', 4),
    ('cleaning-maintenance', 'Cleaning & Maintenance', 5);

CREATE TABLE live_jobs (
    id                    UUID PRIMARY KEY,
    job_code              VARCHAR(32) NOT NULL UNIQUE,
    title                 VARCHAR(120) NOT NULL,
    category_id           VARCHAR(64) NOT NULL REFERENCES live_job_categories (id),
    category_name         VARCHAR(80) NOT NULL,
    description           TEXT NOT NULL,
    experience_preferred  VARCHAR(120) NOT NULL,
    client_id             UUID NOT NULL,
    client_name           VARCHAR(120) NOT NULL,
    client_verified       BOOLEAN NOT NULL DEFAULT FALSE,
    area                  VARCHAR(120) NOT NULL,
    city                  VARCHAR(120) NOT NULL,
    landmark_note         VARCHAR(255) NOT NULL DEFAULT '',
    latitude              DOUBLE PRECISION,
    longitude             DOUBLE PRECISION,
    daily_rate_inr        INTEGER NOT NULL CHECK (daily_rate_inr > 0),
    duration_days         INTEGER NOT NULL CHECK (duration_days BETWEEN 1 AND 90),
    total_vacancies       INTEGER NOT NULL CHECK (total_vacancies BETWEEN 1 AND 100),
    accepted_count        INTEGER NOT NULL DEFAULT 0 CHECK (accepted_count >= 0),
    start_date            DATE NOT NULL,
    working_hours         VARCHAR(100) NOT NULL,
    status                VARCHAR(32) NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    version               BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_live_job_coordinates CHECK (
        (latitude IS NULL AND longitude IS NULL)
        OR (latitude BETWEEN -90 AND 90 AND longitude BETWEEN -180 AND 180)
    )
);

CREATE INDEX idx_live_jobs_discover ON live_jobs (status, start_date, created_at DESC);
CREATE INDEX idx_live_jobs_client ON live_jobs (client_id, created_at DESC);

CREATE TABLE live_job_assignments (
    id               UUID PRIMARY KEY,
    job_id           UUID NOT NULL REFERENCES live_jobs (id) ON DELETE CASCADE,
    worker_id        UUID NOT NULL,
    worker_name      VARCHAR(120) NOT NULL,
    worker_verified  BOOLEAN NOT NULL DEFAULT FALSE,
    distance_km      DOUBLE PRECISION,
    status           VARCHAR(24) NOT NULL,
    accepted_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at     TIMESTAMPTZ,
    CONSTRAINT uq_live_job_assignment_worker UNIQUE (job_id, worker_id)
);

CREATE INDEX idx_live_job_assignments_worker ON live_job_assignments (worker_id, accepted_at DESC);
CREATE INDEX idx_live_job_assignments_job ON live_job_assignments (job_id, accepted_at);

CREATE TABLE live_job_notifications (
    id          UUID PRIMARY KEY,
    user_id     UUID NOT NULL,
    job_id      UUID REFERENCES live_jobs (id) ON DELETE SET NULL,
    title       VARCHAR(120) NOT NULL,
    body        VARCHAR(500) NOT NULL,
    is_read     BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_live_job_notifications_user ON live_job_notifications (user_id, created_at DESC);

CREATE TABLE live_job_reports (
    id             UUID PRIMARY KEY,
    reporter_id    UUID NOT NULL,
    target_user_id UUID,
    job_id         UUID NOT NULL REFERENCES live_jobs (id) ON DELETE CASCADE,
    reason         VARCHAR(1000) NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_live_job_reports_job ON live_job_reports (job_id, created_at DESC);
