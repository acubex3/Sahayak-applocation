CREATE TABLE subscription_plan_prices (
    plan_type VARCHAR(16) PRIMARY KEY CHECK (plan_type IN ('WEEKLY', 'MONTHLY', 'SINGLE')),
    price INTEGER CHECK (price BETWEEN 1 AND 50000),
    enabled BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ,
    CHECK (NOT enabled OR price IS NOT NULL)
);
INSERT INTO subscription_plan_prices (plan_type) VALUES ('WEEKLY'), ('MONTHLY'), ('SINGLE');
