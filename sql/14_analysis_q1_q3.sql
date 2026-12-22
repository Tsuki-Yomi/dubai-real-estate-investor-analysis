-- Q1a. Price levels by area: ready resale units, 2025, areas with 30+ sales
SELECT a.area_name, p.sales,
       ROUND(p.p25_ppsqm) AS p25, ROUND(p.median_ppsqm) AS median, ROUND(p.p75_ppsqm) AS p75
FROM analytics.area_year_price p
JOIN analytics.dim_area a USING (area_id)
WHERE p.sale_year = 2025 AND p.sales_segment = 'Ready resale' AND p.meets_min_sales
ORDER BY p.median_ppsqm DESC;

-- Q1b. Spread across those areas
SELECT COUNT(*) AS areas,
       ROUND(MIN(median_ppsqm)) AS lowest_median,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY median_ppsqm)) AS median_of_area_medians,
       ROUND(MAX(median_ppsqm)) AS highest_median,
       ROUND((MAX(median_ppsqm) / MIN(median_ppsqm))::numeric, 1) AS top_to_bottom_ratio
FROM analytics.area_year_price
WHERE sale_year = 2025 AND sales_segment = 'Ready resale' AND meets_min_sales;

-- Q2a. Citywide ready-unit median by year (reference only: the mix of areas changes over time)
SELECT sale_year, COUNT(*) AS sales,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)) AS median_ppsqm
FROM analytics.fact_sales
WHERE residential_benchmark_ok AND property_type = 'Unit' AND sales_segment = 'Ready resale'
  AND sale_year BETWEEN 2015 AND 2026
GROUP BY 1 ORDER BY 1;

-- Q2b. Growth by area, ready units (change y0 and y1 to test other windows)
WITH p AS (SELECT 2020 AS y0, 2025 AS y1)
SELECT a.area_name, s.sales AS sales_y0, e.sales AS sales_y1,
       ROUND(s.median_ppsqm) AS median_y0, ROUND(e.median_ppsqm) AS median_y1,
       ROUND((100 * (e.median_ppsqm / s.median_ppsqm - 1))::numeric, 1) AS growth_pct,
       ROUND((100 * (POWER(e.median_ppsqm / s.median_ppsqm, 1.0 / (p.y1 - p.y0)) - 1))::numeric, 1) AS cagr_pct
FROM p
JOIN analytics.area_year_price e
  ON e.sale_year = p.y1 AND e.sales_segment = 'Ready resale' AND e.meets_min_sales
JOIN analytics.area_year_price s
  ON s.area_id = e.area_id AND s.sales_segment = e.sales_segment
 AND s.sale_year = p.y0 AND s.meets_min_sales
JOIN analytics.dim_area a ON a.area_id = e.area_id
ORDER BY growth_pct DESC;

-- Q3a. Off-plan vs ready, citywide, by year
WITH y AS (
  SELECT sale_year,
    COUNT(*) FILTER (WHERE sales_segment = 'Off-plan sale') AS offplan_sales,
    COUNT(*) FILTER (WHERE sales_segment = 'Ready resale') AS ready_sales,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)
      FILTER (WHERE sales_segment = 'Off-plan sale') AS offplan_median,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)
      FILTER (WHERE sales_segment = 'Ready resale') AS ready_median
  FROM analytics.fact_sales
  WHERE residential_benchmark_ok AND property_type = 'Unit'
    AND sales_segment IN ('Off-plan sale', 'Ready resale')
    AND sale_year BETWEEN 2015 AND 2026
  GROUP BY 1)
SELECT sale_year, offplan_sales, ready_sales,
       ROUND(offplan_median) AS offplan_median, ROUND(ready_median) AS ready_median,
       ROUND((100 * (offplan_median / ready_median - 1))::numeric, 1) AS premium_pct
FROM y ORDER BY sale_year;

-- Q3b. Off-plan premium by area, 2025 (30+ sales in both segments)
SELECT a.area_name, o.sales AS offplan_sales, r.sales AS ready_sales,
       ROUND(o.median_ppsqm) AS offplan_median, ROUND(r.median_ppsqm) AS ready_median,
       ROUND((100 * (o.median_ppsqm / r.median_ppsqm - 1))::numeric, 1) AS premium_pct
FROM analytics.area_year_price o
JOIN analytics.area_year_price r
  ON r.area_id = o.area_id AND r.sale_year = o.sale_year
 AND r.sales_segment = 'Ready resale' AND r.meets_min_sales
JOIN analytics.dim_area a ON a.area_id = o.area_id
WHERE o.sale_year = 2025 AND o.sales_segment = 'Off-plan sale' AND o.meets_min_sales
ORDER BY premium_pct DESC;

-- Q3c. Like-for-like by bedrooms, citywide, 2025
WITH b AS (
  SELECT bedrooms,
    COUNT(*) FILTER (WHERE sales_segment = 'Off-plan sale') AS offplan_sales,
    COUNT(*) FILTER (WHERE sales_segment = 'Ready resale') AS ready_sales,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)
      FILTER (WHERE sales_segment = 'Off-plan sale') AS offplan_median,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)
      FILTER (WHERE sales_segment = 'Ready resale') AS ready_median
  FROM analytics.fact_sales
  WHERE residential_benchmark_ok AND property_type = 'Unit' AND sale_year = 2025
    AND bedrooms BETWEEN 0 AND 3 AND sales_segment IN ('Off-plan sale', 'Ready resale')
  GROUP BY 1)
SELECT bedrooms, offplan_sales, ready_sales,
       ROUND(offplan_median) AS offplan_median, ROUND(ready_median) AS ready_median,
       ROUND((100 * (offplan_median / ready_median - 1))::numeric, 1) AS premium_pct
FROM b ORDER BY bedrooms;