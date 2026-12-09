ALTER TABLE sahayak_rates ADD COLUMN partner_approved BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE partner_rate_proposals (
    id UUID PRIMARY KEY,
    sahayak_id VARCHAR(64) NOT NULL REFERENCES sahayaks(id),
    title VARCHAR(160) NOT NULL,
    subtitle VARCHAR(255) NOT NULL,
    price INTEGER NOT NULL CHECK (price BETWEEN 0 AND 50000),
    status VARCHAR(16) NOT NULL CHECK (status IN ('PENDING', 'ACCEPTED', 'SUPERSEDED')),
    created_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX idx_partner_rate_proposals ON partner_rate_proposals(sahayak_id, status);
