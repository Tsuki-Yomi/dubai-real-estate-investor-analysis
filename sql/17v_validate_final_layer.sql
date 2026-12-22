-- 1. Bulk days (expect 95 days and 2,263 rows)
SELECT COUNT(*) AS bulk_days, SUM(n) AS bulk_rows FROM analytics.bulk_days;

-- 2. Fact flags (expect bulk_rows 2,263; analysis_rows 1,052,526)
SELECT COUNT(*) AS rows_,
       COUNT(*) FILTER (WHERE bulk_flag) AS bulk_rows,
       COUNT(*) FILTER (WHERE analysis_ok) AS analysis_rows
FROM analytics.fact_sales;

-- 3. 2025 ready-unit medians that moved by more than 1% after removing bulk rows
WITH w AS (
  SELECT area_id, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS med_with
  FROM analytics.fact_sales
  WHERE residential_benchmark_ok AND property_type = 'Unit' AND sales_segment = 'Ready resale' AND sale_year = 2025
  GROUP BY 1)
SELECT a.area_name, p.sales AS sales_after, ROUND(w.med_with) AS median_with_bulk,
       ROUND(p.median_ppsqm) AS median_without_bulk,
       ROUND((100 * (p.median_ppsqm / w.med_with - 1))::numeric, 1) AS change_pct
FROM analytics.area_year_price p JOIN w USING (area_id) JOIN analytics.dim_area a USING (area_id)
WHERE p.sale_year = 2025 AND p.sales_segment = 'Ready resale'
  AND ABS(p.median_ppsqm / w.med_with - 1) > 0.01
ORDER BY ABS(p.median_ppsqm / w.med_with - 1) DESC;

-- 4. Delivery view
SELECT is_overdue, COUNT(*) AS projects, SUM(no_of_units) AS units
FROM analytics.project_delivery GROUP BY 1;

-- 5. Community names (expect 9 rows)
SELECT area_name, community_name FROM analytics.dim_area
WHERE area_name <> community_name ORDER BY 1;

-- 6. Area-year qualifying counts after the bulk rule
SELECT sales_segment, COUNT(*) AS area_years, COUNT(*) FILTER (WHERE meets_min_sales) AS with_30_plus_sales
FROM analytics.area_year_price GROUP BY 1 ORDER BY 1;