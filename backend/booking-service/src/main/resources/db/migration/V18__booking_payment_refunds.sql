ALTER TABLE payment_orders
    ADD COLUMN gateway_refund_id VARCHAR(128),
    ADD COLUMN refund_status VARCHAR(32);

CREATE UNIQUE INDEX ux_payment_gateway_refund
    ON payment_orders (gateway_refund_id)
    WHERE gateway_refund_id IS NOT NULL;
