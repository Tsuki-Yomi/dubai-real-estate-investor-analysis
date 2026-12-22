DROP TABLE IF EXISTS analytics.area_year_price;
CREATE TABLE analytics.area_year_price AS
SELECT area_id, sale_year, sales_segment,
       COUNT(*) FILTER (WHERE analysis_ok)  AS sales,
       COUNT(*) FILTER (WHERE bulk_flag)    AS bulk_excluded,
       ROUND(100.0 * COUNT(*) FILTER (WHERE bulk_flag) / COUNT(*), 1) AS pct_bulk,
       PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY meter_sale_price) FILTER (WHERE analysis_ok) AS p25_ppsqm,
       PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY meter_sale_price) FILTER (WHERE analysis_ok) AS median_ppsqm,
       PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY meter_sale_price) FILTER (WHERE analysis_ok) AS p75_ppsqm,
       (COUNT(*) FILTER (WHERE analysis_ok) >= 30) AS meets_min_sales
FROM analytics.fact_sales
WHERE residential_benchmark_ok AND property_type = 'Unit'
  AND sales_segment IN ('Ready resale', 'Off-plan sale', 'Delayed Sell')
  AND sale_year BETWEEN 2015 AND 2026
GROUP BY area_id, sale_year, sales_segment;
ALTER TABLE analytics.area_year_price ADD PRIMARY KEY (area_id, sale_year, sales_segment);