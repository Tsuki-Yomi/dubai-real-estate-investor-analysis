-- 1. Bulk days and rows (v1 was 95 days and 2,263 rows; expect more)
SELECT COUNT(*) AS bulk_days, SUM(n) AS bulk_rows FROM analytics.bulk_days;

-- 2. Fact flags
SELECT COUNT(*) AS rows_,
       COUNT(*) FILTER (WHERE bulk_flag) AS bulk_rows,
       COUNT(*) FILTER (WHERE analysis_ok) AS analysis_rows
FROM analytics.fact_sales;

-- 3. Al Qusais Industrial Fifth after the new rule
SELECT p.sale_year, p.sales, ROUND(p.median_ppsqm) AS median_ppsqm, p.meets_min_sales
FROM analytics.area_year_price p JOIN analytics.dim_area a USING (area_id)
WHERE a.area_name = 'Al Qusais Industrial Fifth' AND p.sales_segment = 'Ready resale'
ORDER BY p.sale_year DESC LIMIT 5;

-- 4. Days caught only by the looser rule (check they look like real bulk, not busy genuine days)
SELECT a.area_name, b.instance_date, b.n, b.n_within_5pct, ROUND(b.median_ppsqm) AS median_ppsqm
FROM analytics.bulk_days b JOIN analytics.dim_area a USING (area_id)
WHERE b.n_within_5pct < b.n
ORDER BY b.n DESC LIMIT 20;

-- 5. 2025 ready-unit medians that moved more than 1% compared with no bulk exclusion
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

-- 6. Qualifying area-years (v1: Ready resale 395)
SELECT sales_segment, COUNT(*) AS area_years, COUNT(*) FILTER (WHERE meets_min_sales) AS with_30_plus_sales
FROM analytics.area_year_price GROUP BY 1 ORDER BY 1;