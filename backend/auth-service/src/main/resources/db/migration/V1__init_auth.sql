CREATE TABLE users (
    id                    UUID PRIMARY KEY,
    role                  VARCHAR(20)  NOT NULL CHECK (role IN ('CUSTOMER', 'SAHAYAK')),
    name                  VARCHAR(120) NOT NULL,
    mobile                VARCHAR(10)  NOT NULL UNIQUE,
    email                 VARCHAR(254) NOT NULL UNIQUE,
    password_hash         VARCHAR(100) NOT NULL,
    mobile_verified       BOOLEAN      NOT NULL DEFAULT FALSE,
    photo_url             VARCHAR(500),
    shop_name             VARCHAR(160),
    address               VARCHAR(500),
    latitude              DOUBLE PRECISION,
    longitude             DOUBLE PRECISION,
    id_proof_url          VARCHAR(500),
    deletion_requested_at TIMESTAMPTZ,
    created_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE otp_codes (
    id          UUID PRIMARY KEY,
    mobile      VARCHAR(10)  NOT NULL,
    purpose     VARCHAR(30)  NOT NULL CHECK (purpose IN ('LOGIN', 'MOBILE_CHANGE')),
    code_hash   VARCHAR(100) NOT NULL,
    attempts    INT          NOT NULL DEFAULT 0,
    expires_at  TIMESTAMPTZ  NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX idx_otp_codes_lookup ON otp_codes (mobile, purpose, created_at DESC);
