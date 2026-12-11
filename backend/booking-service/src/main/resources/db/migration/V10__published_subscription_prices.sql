ALTER TABLE subscription_plan_prices
    ADD COLUMN published_price INTEGER CHECK (published_price BETWEEN 1 AND 50000);
