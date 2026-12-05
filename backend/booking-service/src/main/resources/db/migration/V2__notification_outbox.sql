CREATE TABLE notification_outbox (
    id               UUID PRIMARY KEY,
    user_id          UUID NOT NULL,
    kind             VARCHAR(32) NOT NULL,
    title            VARCHAR(160) NOT NULL,
    body             TEXT NOT NULL,
    booking_id       UUID NOT NULL,
    status           VARCHAR(16) NOT NULL,
    attempts         INTEGER NOT NULL DEFAULT 0,
    next_attempt_at  TIMESTAMPTZ NOT NULL,
    last_error       VARCHAR(500),
    created_at       TIMESTAMPTZ NOT NULL,
    sent_at          TIMESTAMPTZ
);

CREATE INDEX idx_notification_outbox_due ON notification_outbox (status, next_attempt_at);
