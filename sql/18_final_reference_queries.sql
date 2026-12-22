-- Q2a. Citywide ready-unit median by year
SELECT sale_year, COUNT(*) AS sales,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)) AS median_ppsqm
FROM analytics.fact_sales
WHERE analysis_ok AND property_type = 'Unit' AND sales_segment = 'Ready resale'
  AND sale_year BETWEEN 2015 AND 2026
GROUP BY 1 ORDER BY 1;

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
  WHERE analysis_ok AND property_type = 'Unit'
    AND sales_segment IN ('Off-plan sale', 'Ready resale') AND sale_year BETWEEN 2015 AND 2026
  GROUP BY 1)
SELECT sale_year, offplan_sales, ready_sales,
       ROUND(offplan_median) AS offplan_median, ROUND(ready_median) AS ready_median,
       ROUND((100 * (offplan_median / ready_median - 1))::numeric, 1) AS price_gap_pct
FROM y ORDER BY sale_year;

-- Q3c. Like-for-like by bedrooms, 2025
WITH b AS (
  SELECT bedrooms,
    COUNT(*) FILTER (WHERE sales_segment = 'Off-plan sale') AS offplan_sales,
    COUNT(*) FILTER (WHERE sales_segment = 'Ready resale') AS ready_sales,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)
      FILTER (WHERE sales_segment = 'Off-plan sale') AS offplan_median,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)
      FILTER (WHERE sales_segment = 'Ready resale') AS ready_median
  FROM analytics.fact_sales
  WHERE analysis_ok AND property_type = 'Unit' AND sale_year = 2025
    AND bedrooms BETWEEN 0 AND 3 AND sales_segment IN ('Off-plan sale', 'Ready resale')
  GROUP BY 1)
SELECT bedrooms, offplan_sales, ready_sales,
       ROUND(offplan_median) AS offplan_median, ROUND(ready_median) AS ready_median,
       ROUND((100 * (offplan_median / ready_median - 1))::numeric, 1) AS price_gap_pct
FROM b ORDER BY bedrooms;