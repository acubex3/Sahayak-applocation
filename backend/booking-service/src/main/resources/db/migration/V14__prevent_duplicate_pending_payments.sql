CREATE UNIQUE INDEX uk_payment_pending_reference
    ON payment_orders (user_id, purpose, reference_id)
    WHERE status = 'CREATED' AND reference_id IS NOT NULL AND purpose <> 'COMMISSION_SETTLEMENT';

CREATE UNIQUE INDEX uk_payment_pending_null_reference
    ON payment_orders (user_id, purpose)
    WHERE status = 'CREATED' AND reference_id IS NULL AND purpose <> 'COMMISSION_SETTLEMENT';

CREATE UNIQUE INDEX uk_payment_pending_commission
    ON payment_orders (user_id)
    WHERE status = 'CREATED' AND purpose = 'COMMISSION_SETTLEMENT';
