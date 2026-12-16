ALTER TABLE partner_rate_proposals
    DROP CONSTRAINT partner_rate_proposals_status_check;

ALTER TABLE partner_rate_proposals
    ADD CONSTRAINT partner_rate_proposals_status_check
        CHECK (status IN ('PENDING', 'ACCEPTED', 'SUPERSEDED', 'WITHDRAWN'));
