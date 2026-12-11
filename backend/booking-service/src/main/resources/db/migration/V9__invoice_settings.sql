CREATE TABLE invoice_settings (
    setting_key VARCHAR(40) PRIMARY KEY,
    setting_value VARCHAR(1000) NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
