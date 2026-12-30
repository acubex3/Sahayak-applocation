ALTER TABLE bookings
    ADD COLUMN customer_reminder_sent_at TIMESTAMPTZ;

CREATE INDEX idx_bookings_due_customer_reminders
    ON bookings (scheduled_at)
    WHERE status = 'ACCEPTED' AND customer_reminder_sent_at IS NULL;
