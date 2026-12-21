UPDATE app_runtime_config
SET support_phone = '8147159681'
WHERE support_phone IS NULL OR BTRIM(support_phone) = '';
