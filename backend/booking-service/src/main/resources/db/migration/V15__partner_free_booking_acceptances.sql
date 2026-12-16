ALTER TABLE partner_access_grants
    ADD COLUMN usage_limit INTEGER,
    ADD COLUMN usage_count INTEGER NOT NULL DEFAULT 0;

ALTER TABLE partner_access_grants
    ADD CONSTRAINT ck_partner_access_usage
        CHECK (usage_limit IS NULL OR (usage_limit > 0 AND usage_count >= 0));

CREATE UNIQUE INDEX ux_partner_access_free_trial
    ON partner_access_grants (partner_id)
    WHERE reason = 'FREE_TRIAL';
