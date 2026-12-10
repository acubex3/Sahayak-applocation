ALTER TABLE bookings
    ADD COLUMN customer_phone VARCHAR(15),
    ADD COLUMN sahayak_phone  VARCHAR(15),
    ADD COLUMN rating         SMALLINT CHECK (rating BETWEEN 1 AND 5),
    ADD COLUMN review_text    VARCHAR(500),
    ADD COLUMN rated_at       TIMESTAMPTZ;
