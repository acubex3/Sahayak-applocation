ALTER TABLE app_runtime_config
    ADD COLUMN booking_platform_charge_draft INTEGER,
    ADD COLUMN booking_platform_charge_published INTEGER,
    ADD COLUMN booking_platform_charge_published_at TIMESTAMPTZ;
