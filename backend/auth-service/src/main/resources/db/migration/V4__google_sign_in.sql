-- Google accounts have no mobile or password until the user completes registration.
ALTER TABLE users ALTER COLUMN mobile DROP NOT NULL;
ALTER TABLE users ALTER COLUMN password_hash DROP NOT NULL;

ALTER TABLE users
    ADD COLUMN google_sub        VARCHAR(255) UNIQUE,
    ADD COLUMN profile_complete  BOOLEAN NOT NULL DEFAULT TRUE;
