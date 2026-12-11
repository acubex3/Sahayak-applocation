CREATE TABLE sahayak_media (
    id            UUID         PRIMARY KEY,
    sahayak_id    VARCHAR(64)  NOT NULL REFERENCES sahayaks (id) ON DELETE CASCADE,
    kind          VARCHAR(10)  NOT NULL CHECK (kind IN ('PHOTO', 'VIDEO')),
    content_type  VARCHAR(60)  NOT NULL,
    size_bytes    BIGINT       NOT NULL,
    data          BYTEA        NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX idx_sahayak_media_sahayak ON sahayak_media (sahayak_id, created_at);
