-- DPDP Act 2023 support: age, consent record, nominee, erasure state and privacy requests.

ALTER TABLE users ADD COLUMN date_of_birth     DATE;
ALTER TABLE users ADD COLUMN terms_accepted_at TIMESTAMPTZ;
ALTER TABLE users ADD COLUMN policy_version    VARCHAR(20);
ALTER TABLE users ADD COLUMN nominee_name      VARCHAR(120);
ALTER TABLE users ADD COLUMN nominee_relation  VARCHAR(40);
ALTER TABLE users ADD COLUMN nominee_mobile    VARCHAR(10);
ALTER TABLE users ADD COLUMN erased_at         TIMESTAMPTZ;

-- Erased accounts keep their row (for audit and booking references) but lose their email and mobile.
ALTER TABLE users ALTER COLUMN email DROP NOT NULL;
ALTER TABLE users ALTER COLUMN mobile DROP NOT NULL;

CREATE TABLE privacy_requests (
    id           UUID PRIMARY KEY,
    user_id      UUID         NOT NULL REFERENCES users (id),
    type         VARCHAR(20)  NOT NULL CHECK (type IN ('GRIEVANCE', 'CORRECTION', 'ACCESS', 'OTHER')),
    message      VARCHAR(2000) NOT NULL,
    status       VARCHAR(20)  NOT NULL CHECK (status IN ('OPEN', 'RESOLVED')),
    due_at       TIMESTAMPTZ  NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    resolved_at  TIMESTAMPTZ
);

CREATE INDEX idx_privacy_requests_user ON privacy_requests (user_id, created_at DESC);
CREATE INDEX idx_privacy_requests_open ON privacy_requests (status, due_at);
