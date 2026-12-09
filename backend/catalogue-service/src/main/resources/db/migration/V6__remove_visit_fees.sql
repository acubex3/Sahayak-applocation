UPDATE categories SET default_visit_fee = 0;
ALTER TABLE categories ALTER COLUMN default_visit_fee SET DEFAULT 0;
UPDATE sahayaks SET visit_fee = 0;
