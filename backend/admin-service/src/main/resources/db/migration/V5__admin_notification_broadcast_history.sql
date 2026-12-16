CREATE TABLE admin_notification_broadcast (
    id UUID PRIMARY KEY,
    audience VARCHAR(20) NOT NULL,
    title VARCHAR(160) NOT NULL,
    body VARCHAR(1000) NOT NULL,
    recipients INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(16) NOT NULL,
    created_by VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_admin_notification_broadcast_created_at
    ON admin_notification_broadcast (created_at DESC);
