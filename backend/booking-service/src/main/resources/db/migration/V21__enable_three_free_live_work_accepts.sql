UPDATE access_policy
SET live_work_accept_free_enabled = TRUE,
    live_work_accept_free_limit = 3
WHERE id = 'default';
