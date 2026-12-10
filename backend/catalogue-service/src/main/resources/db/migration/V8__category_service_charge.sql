ALTER TABLE categories ADD COLUMN service_charge INTEGER NOT NULL DEFAULT 0;

UPDATE categories SET service_charge = CASE id
    WHEN 'ac-repair' THEN 499
    WHEN 'appliances' THEN 399
    WHEN 'babysitter' THEN 500
    WHEN 'carpenter' THEN 349
    WHEN 'cleaner' THEN 399
    WHEN 'driver' THEN 450
    WHEN 'electrician' THEN 299
    WHEN 'gardener' THEN 299
    WHEN 'mechanic' THEN 399
    WHEN 'painter' THEN 599
    WHEN 'pest-control' THEN 699
    WHEN 'plumber' THEN 299
    WHEN 'security' THEN 600
    WHEN 'tailor' THEN 199
    WHEN 'tutor' THEN 300
    ELSE 299
END;
