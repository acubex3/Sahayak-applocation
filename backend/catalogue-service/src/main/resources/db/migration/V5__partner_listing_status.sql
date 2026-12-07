ALTER TABLE categories ADD COLUMN default_visit_fee INTEGER NOT NULL DEFAULT 199;

-- Existing listings stay visible; only newly approved partners start as PENDING_ACCEPTANCE.
ALTER TABLE sahayaks ADD COLUMN listing_status VARCHAR(24) NOT NULL DEFAULT 'ACTIVE';
