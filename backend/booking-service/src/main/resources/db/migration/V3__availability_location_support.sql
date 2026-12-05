CREATE TABLE partner_working_hours (
    id                     UUID PRIMARY KEY,
    sahayak_id             VARCHAR(64) NOT NULL,
    weekday                INTEGER NOT NULL CHECK (weekday BETWEEN 1 AND 7),
    is_working             BOOLEAN NOT NULL,
    start_minute           INTEGER NOT NULL CHECK (start_minute BETWEEN 0 AND 1439),
    end_minute             INTEGER NOT NULL CHECK (end_minute BETWEEN 1 AND 1440),
    break_start_minute     INTEGER,
    break_end_minute       INTEGER,
    slot_duration_minutes  INTEGER NOT NULL CHECK (slot_duration_minutes > 0),
    buffer_minutes         INTEGER NOT NULL CHECK (buffer_minutes >= 0),
    CONSTRAINT uq_partner_working_hours UNIQUE (sahayak_id, weekday),
    CONSTRAINT ck_partner_working_hours_range CHECK (end_minute > start_minute)
);

CREATE TABLE partner_blocks (
    id             UUID PRIMARY KEY,
    sahayak_id     VARCHAR(64) NOT NULL,
    block_date     DATE NOT NULL,
    start_minute   INTEGER,
    end_minute     INTEGER,
    reason         VARCHAR(160) NOT NULL DEFAULT '',
    created_at     TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_partner_blocks_sahayak_date ON partner_blocks (sahayak_id, block_date);

CREATE TABLE booking_locations (
    booking_id     UUID PRIMARY KEY,
    lat            DOUBLE PRECISION NOT NULL,
    lng            DOUBLE PRECISION NOT NULL,
    eta_minutes    INTEGER,
    updated_at     TIMESTAMPTZ NOT NULL
);

CREATE TABLE support_tickets (
    id             UUID PRIMARY KEY,
    user_id        UUID NOT NULL,
    reference      VARCHAR(32) NOT NULL UNIQUE,
    category       VARCHAR(80) NOT NULL,
    subject        VARCHAR(160) NOT NULL,
    description    TEXT NOT NULL,
    status         VARCHAR(16) NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_support_tickets_user ON support_tickets (user_id, created_at DESC);

CREATE SEQUENCE support_reference_seq START WITH 1001;
