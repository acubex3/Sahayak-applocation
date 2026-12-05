CREATE TABLE partner_links (
    user_id      UUID PRIMARY KEY,
    sahayak_id   VARCHAR(64) NOT NULL UNIQUE,
    linked_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE SEQUENCE booking_reference_seq START 1;

CREATE TABLE bookings (
    id                            UUID PRIMARY KEY,
    reference                     VARCHAR(32) NOT NULL UNIQUE,
    customer_id                   UUID NOT NULL,
    customer_name                 VARCHAR(120) NOT NULL,
    sahayak_id                    VARCHAR(64) NOT NULL,
    sahayak_name                  VARCHAR(120) NOT NULL,
    sahayak_title                 VARCHAR(160) NOT NULL,
    category_name                 VARCHAR(80) NOT NULL,
    service                       VARCHAR(160) NOT NULL,
    requirements                  TEXT NOT NULL,
    address                       VARCHAR(255) NOT NULL,
    scheduled_at                  TIMESTAMPTZ NOT NULL,
    base_amount                   INTEGER NOT NULL,
    status                        VARCHAR(32) NOT NULL,
    urgent                        BOOLEAN NOT NULL DEFAULT FALSE,
    eta_minutes                   INTEGER,
    accepted_at                   TIMESTAMPTZ,
    started_at                    TIMESTAMPTZ,
    completed_at                  TIMESTAMPTZ,
    decline_reason                VARCHAR(255),
    start_otp_code                VARCHAR(4),
    start_otp_expires_at          TIMESTAMPTZ,
    start_otp_attempts            INTEGER NOT NULL DEFAULT 0,
    completion_otp_code           VARCHAR(4),
    completion_otp_expires_at     TIMESTAMPTZ,
    completion_otp_attempts       INTEGER NOT NULL DEFAULT 0,
    completion_work_description   TEXT,
    completion_service_amount     INTEGER,
    completion_additional_work    TEXT,
    completion_additional_charges INTEGER,
    completion_submitted_at       TIMESTAMPTZ,
    version                       BIGINT NOT NULL DEFAULT 0,
    created_at                    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_bookings_customer ON bookings (customer_id, created_at DESC);
CREATE INDEX idx_bookings_sahayak_schedule ON bookings (sahayak_id, scheduled_at);

CREATE TABLE booking_materials (
    booking_id   UUID NOT NULL REFERENCES bookings (id) ON DELETE CASCADE,
    sort_order   INTEGER NOT NULL,
    name         VARCHAR(120) NOT NULL,
    amount       INTEGER NOT NULL,
    PRIMARY KEY (booking_id, sort_order)
);

CREATE TABLE booking_events (
    id           BIGSERIAL PRIMARY KEY,
    booking_id   UUID NOT NULL REFERENCES bookings (id) ON DELETE CASCADE,
    status       VARCHAR(32) NOT NULL,
    note         VARCHAR(255),
    occurred_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_booking_events_booking ON booking_events (booking_id, occurred_at);
