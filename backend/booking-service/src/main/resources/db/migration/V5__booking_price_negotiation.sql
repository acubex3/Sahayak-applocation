ALTER TABLE bookings
    ADD COLUMN price_agreement_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN offer_id UUID,
    ADD COLUMN offer_amount INTEGER,
    ADD COLUMN offer_by VARCHAR(16),
    ADD CONSTRAINT booking_offer_consistent CHECK (
        (offer_id IS NULL AND offer_amount IS NULL AND offer_by IS NULL)
        OR (offer_id IS NOT NULL AND offer_amount IS NOT NULL AND offer_amount BETWEEN 0 AND 50000
            AND offer_by IS NOT NULL AND offer_by IN ('CUSTOMER', 'SAHAYAK'))
    );
