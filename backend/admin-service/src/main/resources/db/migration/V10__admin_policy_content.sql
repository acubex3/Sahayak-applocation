CREATE TABLE admin_policy_content (
    id UUID PRIMARY KEY,
    document_key VARCHAR(64) NOT NULL UNIQUE,
    title VARCHAR(160) NOT NULL,
    draft_content TEXT NOT NULL DEFAULT '',
    published_content TEXT,
    published_title VARCHAR(160),
    version BIGINT NOT NULL DEFAULT 0,
    published_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);
