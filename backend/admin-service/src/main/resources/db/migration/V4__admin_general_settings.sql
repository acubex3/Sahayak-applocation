ALTER TABLE app_runtime_config
    ADD COLUMN latest_android_version VARCHAR(32) NOT NULL DEFAULT '',
    ADD COLUMN min_supported_android_version VARCHAR(32) NOT NULL DEFAULT '',
    ADD COLUMN support_email VARCHAR(255) NOT NULL DEFAULT 'help.sahayakservice@gmail.com',
    ADD COLUMN support_phone VARCHAR(32) NOT NULL DEFAULT '',
    ADD COLUMN active_cities VARCHAR(1000) NOT NULL DEFAULT '';
