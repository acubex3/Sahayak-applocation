CREATE TABLE home_banners (
    id UUID PRIMARY KEY,
    tag_text VARCHAR(80),
    headline_line_1 VARCHAR(120) NOT NULL,
    headline_line_2 VARCHAR(120),
    subtitle VARCHAR(240),
    button_text VARCHAR(48),
    background_image_url VARCHAR(1000),
    foreground_image_url VARCHAR(1000),
    style_config TEXT NOT NULL DEFAULT '{}',
    animation_config TEXT NOT NULL DEFAULT '{}',
    tap_action VARCHAR(32) NOT NULL DEFAULT 'NONE',
    target_url VARCHAR(1000),
    audience VARCHAR(24) NOT NULL DEFAULT 'ALL_USERS',
    target_city VARCHAR(120),
    target_area VARCHAR(120),
    starts_at TIMESTAMPTZ,
    ends_at TIMESTAMPTZ,
    status VARCHAR(16) NOT NULL DEFAULT 'DRAFT',
    order_index INTEGER NOT NULL DEFAULT 0,
    version BIGINT NOT NULL DEFAULT 0,
    created_by UUID NOT NULL,
    updated_by UUID NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_home_banner_status CHECK (status IN ('DRAFT', 'PUBLISHED', 'DISABLED')),
    CONSTRAINT ck_home_banner_audience CHECK (audience IN ('ALL_USERS', 'NEW_USERS', 'CITY', 'AREA')),
    CONSTRAINT ck_home_banner_action CHECK (tap_action IN
        ('NONE', 'CATEGORY', 'SAHAYAK', 'LIVE_WORK', 'EXTERNAL_URL', 'SCREEN_ROUTE')),
    CONSTRAINT ck_home_banner_schedule CHECK (ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at)
);

CREATE INDEX idx_home_banners_active_order ON home_banners (status, order_index);

CREATE TABLE home_banner_assets (
    id UUID PRIMARY KEY,
    content_type VARCHAR(32) NOT NULL,
    size_bytes INTEGER NOT NULL,
    data BYTEA NOT NULL,
    created_at TIMESTAMPTZ NOT NULL
);
