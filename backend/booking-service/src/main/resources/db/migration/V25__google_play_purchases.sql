CREATE TABLE google_play_purchases (
    id                  UUID PRIMARY KEY,
    user_id             UUID NOT NULL,
    purpose             VARCHAR(40) NOT NULL,
    reference_id        VARCHAR(64) NOT NULL,
    product_id          VARCHAR(128) NOT NULL,
    purchase_token_hash CHAR(64) NOT NULL UNIQUE,
    order_id            VARCHAR(128),
    created_at          TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_google_play_purchases_user
    ON google_play_purchases (user_id, created_at DESC);
