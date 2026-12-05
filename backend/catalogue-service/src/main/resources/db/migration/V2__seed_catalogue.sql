INSERT INTO categories (id, name, sort_order) VALUES
    ('ac-repair', 'AC Repair', 1),
    ('appliances', 'Appliances', 2),
    ('babysitter', 'Babysitter', 3),
    ('carpenter', 'Carpenter', 4),
    ('cleaner', 'Cleaner', 5),
    ('driver', 'Driver', 6),
    ('electrician', 'Electrician', 7),
    ('gardener', 'Gardener', 8),
    ('mechanic', 'Mechanic', 9),
    ('painter', 'Painter', 10),
    ('pest-control', 'Pest Control', 11),
    ('plumber', 'Plumber', 12),
    ('security', 'Security', 13),
    ('tailor', 'Tailor', 14),
    ('tutor', 'Tuition Teacher', 15);

INSERT INTO sahayaks (id, name, title, short_title, category_id, experience_years, rating, review_count,
                      distance_km, visit_fee, availability, busy_until, verified, jobs_done, eta_minutes, about) VALUES
    ('ramesh', 'Ramesh Kumar', 'Master Electrician', 'Electrician', 'electrician', 8, 4.9, 124,
     0.45, 199, 'available', NULL, FALSE, 142, 6,
     'Licensed residential electrician specializing in MCB trips, inverter wiring, ceiling fans, and emergency fault finding in Indiranagar.'),
    ('sunita', 'Sunita Devi', 'Home Care & Errands', 'Home Care & Errands', 'cleaner', 6, 4.8, 89,
     0.70, 249, 'available', NULL, FALSE, 98, 9,
     'Reliable home cleaning and errand support with a focus on punctuality, care and clear pricing.'),
    ('arjun', 'Arjun Kulkarni', 'Electrician', 'Electrician', 'electrician', 5, 4.7, 64,
     1.80, 179, 'busy', '4 PM', FALSE, 77, 14,
     'Electrician for switchboard repair, lighting and general household wiring across Indiranagar and nearby areas.');

INSERT INTO sahayak_skills (sahayak_id, sort_order, skill) VALUES
    ('ramesh', 1, 'Wiring & MCB'),
    ('ramesh', 2, 'Inverter Setup'),
    ('ramesh', 3, 'Fan & Lights'),
    ('ramesh', 4, 'Appliance Fix'),
    ('sunita', 1, 'Deep Cleaning'),
    ('sunita', 2, 'Kitchen & Bath'),
    ('sunita', 3, 'Grocery Errands'),
    ('arjun', 1, 'Switchboard Repair'),
    ('arjun', 2, 'Lighting'),
    ('arjun', 3, 'Wiring');

INSERT INTO sahayak_rates (sahayak_id, sort_order, title, subtitle, price) VALUES
    ('ramesh', 1, 'Inspection & Minor Fix', 'Switch, socket, or fuse check', 199),
    ('ramesh', 2, 'Switchboard Repair', 'MCB replacement & load balancing', 399),
    ('ramesh', 3, 'Inverter Installation', 'Complete home backup wiring', 699),
    ('sunita', 1, 'Home Cleaning', 'Standard 2BHK cleaning', 249),
    ('sunita', 2, 'Deep Cleaning', 'Kitchen, bathrooms and floors', 899),
    ('arjun', 1, 'Inspection & Minor Fix', 'Switch, socket, or fuse check', 179),
    ('arjun', 2, 'Switchboard Repair', 'MCB replacement & load balancing', 399);

INSERT INTO sahayak_reviews (sahayak_id, reviewer_name, rating, comment, created_at) VALUES
    ('ramesh', 'Priya N.', 5.0,
     'Arrived in 8 minutes and fixed our tripped MCB cleanly. Very polite and transparent pricing.', now() - INTERVAL '2 days'),
    ('sunita', 'Kiran S.', 5.0,
     'Very thorough and on time. The kitchen looks brand new.', now() - INTERVAL '7 days'),
    ('arjun', 'Meera R.', 4.5,
     'Fixed the switchboard quickly. Clear about the cost up front.', now() - INTERVAL '3 days');
