ALTER TABLE otp_codes DROP CONSTRAINT IF EXISTS otp_codes_purpose_check;
ALTER TABLE otp_codes ADD CONSTRAINT otp_codes_purpose_check
    CHECK (purpose IN ('LOGIN', 'MOBILE_CHANGE', 'REGISTRATION', 'PASSWORD_RESET'));
