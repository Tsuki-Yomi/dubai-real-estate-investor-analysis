-- A1. How many ready-resale unit sales sit in uniform-price bulk days?
WITH d AS (
  SELECT area_id, instance_date, COUNT(*) AS n,
         MIN(meter_sale_price) AS min_p, MAX(meter_sale_price) AS max_p,
         PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS med_p
  FROM analytics.fact_sales
  WHERE residential_benchmark_ok AND property_type = 'Unit' AND sales_segment = 'Ready resale'
  GROUP BY 1, 2)
SELECT COUNT(*) FILTER (WHERE n >= 10 AND (max_p - min_p) / med_p < 0.10) AS bulk_days,
       SUM(n) FILTER (WHERE n >= 10 AND (max_p - min_p) / med_p < 0.10)   AS rows_in_bulk_days,
       SUM(n) AS all_ready_rows
FROM d;

-- A2. The largest bulk days
SELECT a.area_name, d.instance_date, d.n, ROUND(d.med_p) AS median_ppsqm,
       ROUND((100 * (d.max_p - d.min_p) / d.med_p)::numeric, 1) AS range_pct
FROM (SELECT area_id, instance_date, COUNT(*) AS n,
             MIN(meter_sale_price) AS min_p, MAX(meter_sale_price) AS max_p,
             PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS med_p
      FROM analytics.fact_sales
      WHERE residential_benchmark_ok AND property_type = 'Unit' AND sales_segment = 'Ready resale'
      GROUP BY 1, 2) d
JOIN analytics.dim_area a USING (area_id)
WHERE d.n >= 10 AND (d.max_p - d.min_p) / d.med_p < 0.10
ORDER BY d.n DESC LIMIT 25;

-- A3. Al Satwa, 2025
SELECT f.instance_date, f.property_sub_type, f.bedrooms, ROUND(f.procedure_area, 1) AS sqm,
       ROUND(f.actual_worth) AS price, ROUND(f.meter_sale_price) AS ppsqm, f.project_number
FROM analytics.fact_sales f JOIN analytics.dim_area a USING (area_id)
WHERE a.area_name = 'Al Satwa' AND f.sale_year = 2025
  AND f.residential_benchmark_ok AND f.sales_segment = 'Ready resale' AND f.property_type = 'Unit'
ORDER BY f.instance_date LIMIT 20;

-- B1. Active projects already past their planned end date
SELECT COUNT(*) AS active_with_end,
       COUNT(*) FILTER (WHERE end_date < DATE '2026-11-03') AS past_planned_end,
       ROUND(100.0 * COUNT(*) FILTER (WHERE end_date < DATE '2026-11-03') / COUNT(*), 1) AS pct_past_end,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY percent_completed)
              FILTER (WHERE end_date < DATE '2026-11-03'))::numeric, 1) AS median_pct_done_if_overdue
FROM analytics.dim_project
WHERE project_status = 'ACTIVE' AND end_date IS NOT NULL AND NOT date_order_issue AND NOT status_pct_conflict;

-- B2. Typical progress by stage of planned time (calibration for a peer-based pace measure)
SELECT WIDTH_BUCKET(elapsed_share, 0, 1.0001, 4) AS stage_quartile, COUNT(*) AS projects,
       ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY percent_completed))::numeric, 1) AS p25_pct_done,
       ROUND((PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY percent_completed))::numeric, 1) AS median_pct_done,
       ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY percent_completed))::numeric, 1) AS p75_pct_done
FROM analytics.project_pace GROUP BY 1 ORDER BY 1;

-- B3. Planned supply already past its end date
SELECT COUNT(*) AS projects, SUM(no_of_units) AS units
FROM analytics.dim_project
WHERE project_status IN ('ACTIVE', 'NOT_STARTED', 'PENDING', 'CONDITIONAL_ACTIVATING')
  AND end_date < DATE '2026-11-03' AND NOT date_order_issue;

-- C. Planned units due by end of 2028 vs the depth of the existing resale market (2025 ready sales)
WITH due AS (
  SELECT area_id, SUM(no_of_units) AS units_due
  FROM analytics.dim_project
  WHERE project_status IN ('ACTIVE', 'NOT_STARTED', 'PENDING', 'CONDITIONAL_ACTIVATING')
    AND end_date BETWEEN DATE '2026-11-04' AND DATE '2028-12-31' AND NOT date_order_issue
  GROUP BY 1),
s AS (
  SELECT area_id, sales FROM analytics.area_year_price
  WHERE sale_year = 2025 AND sales_segment = 'Ready resale' AND meets_min_sales)
SELECT a.area_name, due.units_due, s.sales AS ready_sales_2025,
       ROUND(due.units_due::numeric / s.sales, 1) AS units_due_per_resale
FROM due JOIN s USING (area_id) JOIN analytics.dim_area a USING (area_id)
ORDER BY due.units_due DESC LIMIT 20;