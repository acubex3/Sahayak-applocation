CREATE TABLE admin_users (
    id            UUID PRIMARY KEY,
    email         VARCHAR(255) NOT NULL UNIQUE,
    name          VARCHAR(120) NOT NULL,
    password_hash VARCHAR(100) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE admin_activity (
    id          UUID PRIMARY KEY,
    admin_id    UUID         NOT NULL REFERENCES admin_users (id),
    admin_email VARCHAR(255) NOT NULL,
    action      VARCHAR(60)  NOT NULL,
    target_type VARCHAR(40)  NOT NULL,
    target_id   VARCHAR(64)  NOT NULL,
    details     VARCHAR(500),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX idx_admin_activity_created ON admin_activity (created_at DESC);
