ALTER TABLE sahayak_reviews ADD COLUMN booking_id VARCHAR(40);

-- One review per booking; re-submitting updates the existing row.
CREATE UNIQUE INDEX uq_sahayak_reviews_booking ON sahayak_reviews (booking_id) WHERE booking_id IS NOT NULL;
