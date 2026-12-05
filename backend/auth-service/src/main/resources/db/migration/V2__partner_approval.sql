-- Existing accounts were created before approvals existed, so they are treated as approved.
ALTER TABLE users
    ADD COLUMN approval_status  VARCHAR(20) NOT NULL DEFAULT 'APPROVED'
        CHECK (approval_status IN ('PENDING', 'APPROVED', 'REJECTED')),
    ADD COLUMN rejection_reason VARCHAR(500),
    ADD COLUMN reviewed_at      TIMESTAMPTZ;

CREATE INDEX idx_users_role_approval ON users (role, approval_status);
