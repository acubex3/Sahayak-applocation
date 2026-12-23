UPDATE access_policy
SET sahayak_booking_free_enabled = TRUE,
    sahayak_booking_free_limit = 3
WHERE id = 'default';
