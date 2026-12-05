CREATE TABLE notifications (
    id          UUID PRIMARY KEY,
    user_id     UUID NOT NULL,
    kind        VARCHAR(20) NOT NULL CHECK (kind IN ('BOOKING', 'UPDATE', 'JOB_ALERT', 'COMMISSION')),
    title       VARCHAR(160) NOT NULL,
    body        VARCHAR(1000) NOT NULL,
    booking_id  UUID,
    is_read     BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_notifications_user_created ON notifications (user_id, created_at DESC);
