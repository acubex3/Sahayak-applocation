CREATE TABLE subscription_expiry_followups (
    id UUID PRIMARY KEY,
    booking_id UUID NOT NULL,
    customer_id UUID NOT NULL,
    sahayak_id VARCHAR(64) NOT NULL,
    scheduled_at TIMESTAMPTZ NOT NULL,
    next_attempt_at TIMESTAMPTZ NOT NULL,
    status VARCHAR(16) NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0,
    processed_at TIMESTAMPTZ,
    last_error VARCHAR(500),
    CONSTRAINT uk_subscription_followup_booking UNIQUE (booking_id)
);

CREATE INDEX idx_subscription_followup_due
    ON subscription_expiry_followups (status, next_attempt_at);
