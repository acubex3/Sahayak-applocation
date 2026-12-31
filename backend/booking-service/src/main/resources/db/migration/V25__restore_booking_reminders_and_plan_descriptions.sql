ALTER TABLE bookings
    ADD COLUMN IF NOT EXISTS customer_reminder_sent_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_bookings_due_customer_reminders
    ON bookings (scheduled_at)
    WHERE status = 'ACCEPTED' AND customer_reminder_sent_at IS NULL;

ALTER TABLE subscription_plan_prices
    ADD COLUMN IF NOT EXISTS description TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS published_description TEXT NOT NULL DEFAULT '';
