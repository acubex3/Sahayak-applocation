CREATE TABLE partner_access_grants (
    id UUID PRIMARY KEY,
    partner_id UUID NOT NULL,
    starts_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    reason VARCHAR(500),
    created_by VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    revoked_by VARCHAR(255),
    CHECK (expires_at > starts_at)
);
CREATE INDEX idx_partner_access_grants_active ON partner_access_grants(partner_id, expires_at);
