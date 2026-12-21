ALTER TABLE bookings
    ADD COLUMN client_free_booking_access_used BOOLEAN NOT NULL DEFAULT FALSE;
