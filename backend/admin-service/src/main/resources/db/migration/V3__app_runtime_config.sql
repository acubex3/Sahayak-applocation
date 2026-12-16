CREATE TABLE IF NOT EXISTS app_runtime_config (
    id VARCHAR(64) PRIMARY KEY,
    payment_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    payment_mode VARCHAR(32) NOT NULL DEFAULT 'PAY_AFTER_SERVICE',
    payment_gateway VARCHAR(32) NOT NULL DEFAULT 'RAZORPAY',
    key_id VARCHAR(255),
    key_secret VARCHAR(1000),
    webhook_secret VARCHAR(1000),
    payment_test_mode BOOLEAN NOT NULL DEFAULT TRUE,
    ads_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    ad_provider VARCHAR(32) NOT NULL DEFAULT 'NONE',
    banner_ad_unit_id VARCHAR(255),
    interstitial_ad_unit_id VARCHAR(255),
    rewarded_ad_unit_id VARCHAR(255),
    native_ad_unit_id VARCHAR(255),
    app_open_ad_unit_id VARCHAR(255),
    banner_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    interstitial_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    rewarded_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    native_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    app_open_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    interstitial_frequency INTEGER DEFAULT 5,
    rewarded_frequency INTEGER DEFAULT 1,
    ad_test_mode BOOLEAN NOT NULL DEFAULT TRUE
);

ALTER TABLE app_runtime_config
    ADD COLUMN IF NOT EXISTS live_job_free_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS live_job_price INTEGER,
    ADD COLUMN IF NOT EXISTS live_job_subscription_required BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS live_job_offer_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS live_job_offer_type VARCHAR(32),
    ADD COLUMN IF NOT EXISTS live_job_offer_value INTEGER,
    ADD COLUMN IF NOT EXISTS live_job_offer_start_date VARCHAR(32),
    ADD COLUMN IF NOT EXISTS live_job_offer_end_date VARCHAR(32);

INSERT INTO app_runtime_config (id) VALUES ('default')
ON CONFLICT (id) DO NOTHING;
