CREATE TABLE access_policy (
    id VARCHAR(32) PRIMARY KEY,
    client_booking_free_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    client_booking_free_limit INTEGER NOT NULL DEFAULT 3 CHECK (client_booking_free_limit BETWEEN 0 AND 1000),
    sahayak_booking_free_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    sahayak_booking_free_limit INTEGER NOT NULL DEFAULT 3 CHECK (sahayak_booking_free_limit BETWEEN 0 AND 1000),
    live_work_post_free_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    live_work_post_free_limit INTEGER NOT NULL DEFAULT 0 CHECK (live_work_post_free_limit BETWEEN 0 AND 1000),
    live_work_accept_free_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    live_work_accept_free_limit INTEGER NOT NULL DEFAULT 0 CHECK (live_work_accept_free_limit BETWEEN 0 AND 1000)
);

INSERT INTO access_policy (id) VALUES ('default');

CREATE TABLE user_access_grants (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL,
    product VARCHAR(32) NOT NULL CHECK (product IN ('CLIENT_BOOKING', 'LIVE_WORK_POST', 'LIVE_WORK_ACCEPT')),
    starts_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    reason VARCHAR(128) NOT NULL,
    created_by VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    usage_limit INTEGER CHECK (usage_limit IS NULL OR usage_limit > 0),
    usage_count INTEGER NOT NULL DEFAULT 0 CHECK (usage_count >= 0),
    CHECK (expires_at > starts_at)
);

CREATE UNIQUE INDEX ux_user_access_free_trial
    ON user_access_grants (user_id, product)
    WHERE reason = 'FREE_TRIAL';

CREATE UNIQUE INDEX ux_user_access_payment
    ON user_access_grants (user_id, product, reason)
    WHERE reason LIKE 'PAYMENT:%';

CREATE INDEX ix_user_access_active
    ON user_access_grants (user_id, product, starts_at, expires_at)
    WHERE revoked_at IS NULL;

CREATE TABLE live_work_subscription_plan_prices (
    plan_scope VARCHAR(16) NOT NULL CHECK (plan_scope IN ('POST', 'ACCEPT')),
    plan_type VARCHAR(16) NOT NULL CHECK (plan_type IN ('WEEKLY', 'MONTHLY', 'SINGLE')),
    price INTEGER CHECK (price BETWEEN 1 AND 50000),
    enabled BOOLEAN NOT NULL DEFAULT FALSE,
    published_price INTEGER CHECK (published_price BETWEEN 1 AND 50000),
    updated_at TIMESTAMPTZ,
    PRIMARY KEY (plan_scope, plan_type),
    CHECK (NOT enabled OR price IS NOT NULL)
);

INSERT INTO live_work_subscription_plan_prices (plan_scope, plan_type)
VALUES
    ('POST', 'WEEKLY'), ('POST', 'MONTHLY'), ('POST', 'SINGLE'),
    ('ACCEPT', 'WEEKLY'), ('ACCEPT', 'MONTHLY'), ('ACCEPT', 'SINGLE');
