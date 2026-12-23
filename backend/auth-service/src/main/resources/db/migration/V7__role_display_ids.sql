CREATE SEQUENCE customer_display_id_seq START WITH 1;
CREATE SEQUENCE sahayak_display_id_seq START WITH 1;

ALTER TABLE users ADD COLUMN display_id VARCHAR(24);

WITH numbered AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY created_at, id) AS sequence
    FROM users
    WHERE role = 'CUSTOMER'
)
UPDATE users AS account
SET display_id = 'C' || numbered.sequence
FROM numbered
WHERE account.id = numbered.id;

WITH numbered AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY created_at, id) AS sequence
    FROM users
    WHERE role = 'SAHAYAK'
)
UPDATE users AS account
SET display_id = 'S' || numbered.sequence
FROM numbered
WHERE account.id = numbered.id;

SELECT setval(
    'customer_display_id_seq',
    COALESCE(MAX(SUBSTRING(display_id FROM 2)::BIGINT), 1),
    COUNT(*) > 0
)
FROM users
WHERE role = 'CUSTOMER';

SELECT setval(
    'sahayak_display_id_seq',
    COALESCE(MAX(SUBSTRING(display_id FROM 2)::BIGINT), 1),
    COUNT(*) > 0
)
FROM users
WHERE role = 'SAHAYAK';

ALTER TABLE users ALTER COLUMN display_id SET NOT NULL;
ALTER TABLE users ADD CONSTRAINT uk_users_display_id UNIQUE (display_id);
