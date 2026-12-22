-- 1. Expect 11 rows
SELECT area_name, community_name FROM analytics.dim_area WHERE area_name <> community_name ORDER BY 1;

-- 2. The most common buildings in the two unverified areas: tell me if they look right
SELECT a.area_name, t.building_name, COUNT(*) AS n
FROM clean.transactions t JOIN clean.areas a USING (area_id)
WHERE a.area_name IN ('Marsa Dubai', 'Burj Khalifa') AND t.building_name IS NOT NULL
GROUP BY 1, 2 ORDER BY 1, 3 DESC LIMIT 20;