ALTER TABLE subscription_plan_prices
    DROP CONSTRAINT IF EXISTS subscription_plan_prices_plan_type_check;

ALTER TABLE subscription_plan_prices
    ALTER COLUMN plan_type TYPE VARCHAR(32),
    ADD COLUMN display_name VARCHAR(80),
    ADD COLUMN duration_days INTEGER,
    ADD COLUMN published_display_name VARCHAR(80),
    ADD COLUMN published_duration_days INTEGER;

UPDATE subscription_plan_prices
SET display_name = CASE plan_type
        WHEN 'WEEKLY' THEN 'Weekly'
        WHEN 'MONTHLY' THEN 'Monthly'
        ELSE 'Single booking'
    END,
    duration_days = CASE plan_type
        WHEN 'WEEKLY' THEN 7
        WHEN 'MONTHLY' THEN 30
        ELSE 36500
    END,
    published_display_name = CASE plan_type
        WHEN 'WEEKLY' THEN 'Weekly'
        WHEN 'MONTHLY' THEN 'Monthly'
        ELSE 'Single booking'
    END,
    published_duration_days = CASE plan_type
        WHEN 'WEEKLY' THEN 7
        WHEN 'MONTHLY' THEN 30
        ELSE 36500
    END;

ALTER TABLE subscription_plan_prices
    ADD CONSTRAINT ck_subscription_plan_duration CHECK (duration_days BETWEEN 1 AND 36500),
    ADD CONSTRAINT ck_subscription_plan_name CHECK (display_name IS NULL OR length(display_name) <= 80);
