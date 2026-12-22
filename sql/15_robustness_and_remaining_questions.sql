-- A. Most uniform area-year prices (2025 ready units): IQR as % of the median
SELECT a.area_name, p.sales, ROUND(p.median_ppsqm) AS median,
       ROUND((100 * (p.p75_ppsqm - p.p25_ppsqm) / p.median_ppsqm)::numeric, 1) AS iqr_pct_of_median
FROM analytics.area_year_price p JOIN analytics.dim_area a USING (area_id)
WHERE p.sale_year = 2025 AND p.sales_segment = 'Ready resale' AND p.meets_min_sales
ORDER BY iqr_pct_of_median LIMIT 10;

-- A2. Look at the suspicious area's sales
SELECT f.instance_date, f.property_sub_type, f.bedrooms, ROUND(f.procedure_area, 1) AS sqm,
       ROUND(f.actual_worth) AS price, ROUND(f.meter_sale_price) AS ppsqm, f.project_number
FROM analytics.fact_sales f JOIN analytics.dim_area a USING (area_id)
WHERE a.area_name = 'Al Qusais Industrial Fifth' AND f.sale_year = 2025
  AND f.residential_benchmark_ok AND f.sales_segment = 'Ready resale' AND f.property_type = 'Unit'
ORDER BY f.instance_date LIMIT 20;

-- B. Growth in three windows side by side (ready units; areas qualifying in both years of each window)
WITH y AS (
  SELECT area_id,	
    MAX(median_ppsqm) FILTER (WHERE sale_year = 2015 AND meets_min_sales) AS m2015,
    MAX(median_ppsqm) FILTER (WHERE sale_year = 2020 AND meets_min_sales) AS m2020,
    MAX(median_ppsqm) FILTER (WHERE sale_year = 2021 AND meets_min_sales) AS m2021,
    MAX(median_ppsqm) FILTER (WHERE sale_year = 2025 AND meets_min_sales) AS m2025
  FROM analytics.area_year_price WHERE sales_segment = 'Ready resale' GROUP BY area_id)
SELECT a.area_name,
  ROUND((100 * (POWER(m2025 / m2015, 1.0 / 10) - 1))::numeric, 1) AS cagr_2015_2025,
  ROUND((100 * (POWER(m2025 / m2020, 1.0 / 5)  - 1))::numeric, 1) AS cagr_2020_2025,
  ROUND((100 * (POWER(m2025 / m2021, 1.0 / 4)  - 1))::numeric, 1) AS cagr_2021_2025
FROM y JOIN analytics.dim_area a USING (area_id)
WHERE m2025 IS NOT NULL AND (m2015 IS NOT NULL OR m2020 IS NOT NULL OR m2021 IS NOT NULL)
ORDER BY cagr_2021_2025 DESC NULLS LAST;

-- C1. Project fill rates for the pipeline analysis
SELECT project_status, COUNT(*) AS projects,
       COUNT(*) FILTER (WHERE end_date IS NOT NULL) AS has_end,
       COUNT(*) FILTER (WHERE no_of_units > 0) AS has_units,
       SUM(no_of_units) AS total_units
FROM analytics.dim_project GROUP BY 1 ORDER BY 2 DESC;

-- C2. Supply pipeline: planned completions by year (not finished, not cancelled)
SELECT EXTRACT(YEAR FROM end_date)::int AS planned_end_year,
       COUNT(*) AS projects, SUM(no_of_units) AS units, SUM(no_of_villas) AS villas
FROM analytics.dim_project
WHERE project_status IN ('ACTIVE', 'NOT_STARTED', 'PENDING', 'CONDITIONAL_ACTIVATING')
  AND end_date >= DATE '2026-11-04' AND NOT date_order_issue
GROUP BY 1 ORDER BY 1;

-- C3. Areas with the most units due by end of 2028
SELECT a.area_name, COUNT(*) AS projects, SUM(p.no_of_units) AS units
FROM analytics.dim_project p JOIN analytics.dim_area a USING (area_id)
WHERE p.project_status IN ('ACTIVE', 'NOT_STARTED', 'PENDING', 'CONDITIONAL_ACTIVATING')
  AND p.end_date BETWEEN DATE '2026-11-04' AND DATE '2028-12-31' AND NOT p.date_order_issue
GROUP BY 1 ORDER BY units DESC NULLS LAST LIMIT 15;

-- D1. Delivery pace view (run this one on its own first; as-of date = data snapshot, 3 Nov 2026)
DROP VIEW IF EXISTS analytics.project_pace;
CREATE VIEW analytics.project_pace AS
SELECT x.*,
       (x.percent_completed / 100.0) - x.elapsed_share AS pace_gap,
       CASE WHEN (x.percent_completed / 100.0) - x.elapsed_share >= 0.10  THEN 'Ahead'
            WHEN (x.percent_completed / 100.0) - x.elapsed_share <= -0.10 THEN 'Behind'
            ELSE 'On pace' END AS pace_status
FROM (SELECT project_id, area_id, percent_completed, start_date, end_date,
             LEAST(1.0, GREATEST(0.0, (DATE '2026-11-03' - start_date)::numeric
                                       / NULLIF(end_date - start_date, 0))) AS elapsed_share
      FROM analytics.dim_project
      WHERE project_status = 'ACTIVE' AND start_date IS NOT NULL AND end_date > start_date
        AND percent_completed IS NOT NULL AND NOT status_pct_conflict AND NOT date_order_issue) x;

-- D2. Pace overview
SELECT pace_status, COUNT(*) AS projects FROM analytics.project_pace GROUP BY 1 ORDER BY 1;

-- D3. Share of active projects behind pace, by area (10+ active projects)
SELECT a.area_name, COUNT(*) AS active_projects,
       ROUND(100.0 * COUNT(*) FILTER (WHERE pace_status = 'Behind') / COUNT(*), 1) AS pct_behind
FROM analytics.project_pace p JOIN analytics.dim_area a USING (area_id)
GROUP BY 1 HAVING COUNT(*) >= 10 ORDER BY pct_behind DESC;

-- E1. Metro and parking: same-area comparison (ready units, 1-2 bedrooms, 2023-2025, 30+ sales on each side)
WITH base AS (
  SELECT area_id, meter_sale_price, has_metro, COALESCE(has_parking, FALSE) AS has_parking
  FROM analytics.fact_sales
  WHERE residential_bench mark_ok AND property_type = 'Unit' AND sales_segment = 'Ready resale'
    AND sale_year BETWEEN 2023 AND 2025 AND bedrooms IN (1, 2)),
f AS (SELECT 'metro' AS feature, area_id, has_metro AS has_feature, meter_sale_price FROM base
      UNION ALL
      SELECT 'parking', area_id, has_parking, meter_sale_price FROM base),
g AS (SELECT feature, area_id, has_feature, COUNT(*) AS sales,
             PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS med
      FROM f GROUP BY 1, 2, 3)
SELECT w.feature, COUNT(*) AS areas_compared,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY 100 * (w.med / wo.med - 1)))::numeric, 1) AS median_diff_pct,
       COUNT(*) FILTER (WHERE w.med > wo.med) AS areas_higher_with_feature
FROM g w JOIN g wo ON wo.feature = w.feature AND wo.area_id = w.area_id
                  AND w.has_feature AND NOT wo.has_feature
WHERE w.sales >= 30 AND wo.sales >= 30
GROUP BY 1;