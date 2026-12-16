ALTER TABLE live_jobs ADD COLUMN client_mobile VARCHAR(32);

INSERT INTO live_job_categories (id, name, sort_order, active)
VALUES ('other', 'Others', 6, TRUE)
ON CONFLICT (id) DO NOTHING;
