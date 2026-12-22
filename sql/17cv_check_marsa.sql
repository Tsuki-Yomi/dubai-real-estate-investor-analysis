SELECT t.building_name, COUNT(*) AS n
FROM clean.transactions t JOIN clean.areas a USING (area_id)
WHERE a.area_name = 'Marsa Dubai' AND t.building_name IS NOT NULL
GROUP BY 1 ORDER BY 2 DESC LIMIT 15;