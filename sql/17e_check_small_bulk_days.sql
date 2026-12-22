-- 1. Flagged days by size band
SELECT CASE WHEN n < 15 THEN '10-14' WHEN n < 25 THEN '15-24'
            WHEN n < 50 THEN '25-49' ELSE '50+' END AS size_band,
       COUNT(*) AS bulk_days, SUM(n) AS rows_flagged
FROM analytics.bulk_days GROUP BY 1 ORDER BY 1;

-- 2. Small flagged days: one building or project (real bulk) or many (busy genuine day)?
SELECT a.area_name, b.instance_date, b.n,
       COUNT(DISTINCT t.building_name) AS buildings,
       COUNT(DISTINCT t.project_number) AS projects
FROM analytics.bulk_days b
JOIN clean.transactions t
  ON t.area_id = b.area_id AND t.instance_date = b.instance_date
 AND t.trans_group_id = 1 AND t.residential_benchmark_ok
 AND t.property_type = 'Unit' AND t.sales_segment = 'Ready resale'
JOIN analytics.dim_area a ON a.area_id = b.area_id
WHERE b.n < 15
GROUP BY 1, 2, 3
ORDER BY buildings DESC, b.n DESC LIMIT 20;

-- 3. Area-years with the largest share of ready-resale sales flagged
SELECT a.area_name, f.sale_year, COUNT(*) AS ready_sales,
       COUNT(*) FILTER (WHERE f.bulk_flag) AS flagged,
       ROUND(100.0 * COUNT(*) FILTER (WHERE f.bulk_flag) / COUNT(*), 1) AS pct_flagged
FROM analytics.fact_sales f JOIN analytics.dim_area a USING (area_id)
WHERE f.residential_benchmark_ok AND f.property_type = 'Unit' AND f.sales_segment = 'Ready resale'
  AND f.sale_year BETWEEN 2015 AND 2025
GROUP BY 1, 2 HAVING COUNT(*) >= 30
ORDER BY pct_flagged DESC LIMIT 15;