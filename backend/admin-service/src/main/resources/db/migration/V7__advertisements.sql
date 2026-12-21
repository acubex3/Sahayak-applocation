CREATE TABLE advertisements (
    id UUID PRIMARY KEY,
    title VARCHAR(120) NOT NULL,
    subtitle VARCHAR(240),
    image_url VARCHAR(1000),
    button_text VARCHAR(48),
    target_type VARCHAR(24) NOT NULL DEFAULT 'NONE',
    target_url VARCHAR(1000),
    positions TEXT NOT NULL,
    priority INTEGER NOT NULL DEFAULT 0,
    display_order INTEGER NOT NULL DEFAULT 0,
    enabled BOOLEAN NOT NULL DEFAULT FALSE,
    starts_at TIMESTAMPTZ,
    ends_at TIMESTAMPTZ,
    impressions BIGINT NOT NULL DEFAULT 0,
    clicks BIGINT NOT NULL DEFAULT 0,
    version BIGINT NOT NULL DEFAULT 0,
    created_by UUID NOT NULL,
    updated_by UUID NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_advertisement_target CHECK (target_type IN
        ('NONE', 'EXTERNAL_URL', 'SUBSCRIPTION', 'OFFER', 'LIVE_WORK', 'BOOKING', 'PROFILE', 'CUSTOM_LINK')),
    CONSTRAINT ck_advertisement_schedule CHECK (ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at)
);

CREATE INDEX idx_advertisements_enabled_order
    ON advertisements (enabled, priority DESC, display_order ASC);
