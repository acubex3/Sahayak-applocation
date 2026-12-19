ALTER TABLE live_jobs
    ADD COLUMN custom_category VARCHAR(50);

INSERT INTO live_job_categories (id, name, sort_order, active) VALUES
    ('electrician', 'Electrician', 7, TRUE),
    ('plumber', 'Plumber', 8, TRUE),
    ('carpenter', 'Carpenter', 9, TRUE),
    ('painter', 'Painter', 10, TRUE),
    ('cleaning', 'Cleaning', 11, TRUE),
    ('ac-repair', 'AC Repair', 12, TRUE),
    ('appliance-repair', 'Appliance Repair', 13, TRUE),
    ('driver', 'Driver', 14, TRUE),
    ('tutor', 'Tutor', 15, TRUE),
    ('home-shifting', 'Home Shifting', 16, TRUE),
    ('gardening', 'Gardening', 17, TRUE),
    ('beautician', 'Beautician', 18, TRUE),
    ('photographer', 'Photographer', 19, TRUE),
    ('event-helper', 'Event Helper', 20, TRUE),
    ('delivery', 'Delivery', 21, TRUE),
    ('computer-repair', 'Computer Repair', 22, TRUE),
    ('mobile-repair', 'Mobile Repair', 23, TRUE)
ON CONFLICT (id) DO NOTHING;

UPDATE live_job_categories
SET name = 'Other', sort_order = 999
WHERE id = 'other';
