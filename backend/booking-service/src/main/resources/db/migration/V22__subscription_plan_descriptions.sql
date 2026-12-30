ALTER TABLE subscription_plan_prices
    ADD COLUMN description TEXT NOT NULL DEFAULT '';

ALTER TABLE subscription_plan_prices
    ADD COLUMN published_description TEXT NOT NULL DEFAULT '';
