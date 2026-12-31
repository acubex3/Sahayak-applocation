ALTER TABLE payment_orders
    ADD COLUMN applied_at TIMESTAMPTZ,
    ADD COLUMN applied_booking_id UUID;

CREATE INDEX idx_payment_platform_fee_unused
    ON payment_orders (user_id, purpose, status, applied_at, created_at);
