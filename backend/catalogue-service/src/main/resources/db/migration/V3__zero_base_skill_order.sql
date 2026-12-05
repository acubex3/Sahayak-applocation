-- JPA @OrderColumn is zero-based; V2 seeded skills 1-based. Re-base in two passes so the unique key never collides.
UPDATE sahayak_skills SET sort_order = sort_order + 1000;
UPDATE sahayak_skills SET sort_order = sort_order - 1001;
