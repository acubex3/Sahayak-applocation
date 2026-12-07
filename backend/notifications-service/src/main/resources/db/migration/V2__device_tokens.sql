CREATE TABLE device_tokens (
    token       VARCHAR(512) PRIMARY KEY,
    user_id     UUID NOT NULL,
    platform    VARCHAR(20) NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_device_tokens_user ON device_tokens (user_id);
