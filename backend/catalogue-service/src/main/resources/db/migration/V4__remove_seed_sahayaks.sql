-- Removes the demo sahayaks inserted by V2. Child rows (skills, rates, reviews,
-- favourites) are removed by ON DELETE CASCADE.
DELETE FROM sahayaks WHERE id IN ('ramesh', 'sunita', 'arjun');
