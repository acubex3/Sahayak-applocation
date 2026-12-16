CREATE TABLE payment_orders (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL,
    idempotency_key VARCHAR(128) NOT NULL,
    purpose VARCHAR(32) NOT NULL,
    reference_id VARCHAR(64),
    amount_inr INTEGER NOT NULL CHECK (amount_inr > 0),
    gateway VARCHAR(32) NOT NULL,
    gateway_order_id VARCHAR(128),
    gateway_payment_id VARCHAR(128),
    status VARCHAR(16) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    paid_at TIMESTAMPTZ,
    CONSTRAINT uk_payment_user_idempotency UNIQUE (user_id, idempotency_key),
    CONSTRAINT uk_payment_gateway_order UNIQUE (gateway_order_id),
    CONSTRAINT uk_payment_gateway_payment UNIQUE (gateway_payment_id)
);

CREATE INDEX idx_payment_user_created ON payment_orders (user_id, created_at DESC);
CREATE INDEX idx_payment_user_purpose_status ON payment_orders (user_id, purpose, status);
