ALTER TABLE bookings
    ADD COLUMN cancellation_request_status VARCHAR(16) NOT NULL DEFAULT 'NONE',
    ADD COLUMN cancellation_reason VARCHAR(500),
    ADD COLUMN cancellation_requested_at TIMESTAMPTZ,
    ADD COLUMN cancellation_response_note VARCHAR(500),
    ADD COLUMN cancellation_responded_at TIMESTAMPTZ;

ALTER TABLE bookings
    ADD CONSTRAINT ck_booking_cancellation_request_status
        CHECK (cancellation_request_status IN ('NONE', 'REQUESTED', 'APPROVED', 'REJECTED'));

CREATE INDEX idx_bookings_cancellation_request
    ON bookings (cancellation_request_status, cancellation_requested_at)
    WHERE cancellation_request_status = 'REQUESTED';
