-- The service category a partner registers for. Customers keep using address/latitude/longitude.
-- Partners registered before this change have no category; admin approval asks them to pick one.
ALTER TABLE users
    ADD COLUMN category_id VARCHAR(60);
