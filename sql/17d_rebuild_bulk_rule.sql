-- 0. Drop dependents first (the view reads bulk_days)
DROP VIEW IF EXISTS analytics.fact_sales;
DROP TABLE IF EXISTS analytics.area_year_price;
DROP TABLE IF EXISTS analytics.bulk_days;

-- 1. Bulk days v2: 10+ ready-resale unit sales on one date in one area,
--    at least 80% of them within 5% of that day's median price per sqm
CREATE TABLE analytics.bulk_days AS
WITH base AS (
  SELECT area_id, instance_date, meter_sale_price
  FROM clean.transactions
  WHERE trans_group_id = 1 AND residential_benchmark_ok AND property_type = 'Unit'
    AND sales_segment = 'Ready resale' AND instance_date IS NOT NULL),
day_stats AS (
  SELECT area_id, instance_date, COUNT(*) AS n,
         PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS median_ppsqm
  FROM base GROUP BY 1, 2 HAVING COUNT(*) >= 10)
SELECT s.area_id, s.instance_date, s.n, s.median_ppsqm,
       COUNT(*) FILTER (WHERE ABS(b.meter_sale_price / s.median_ppsqm - 1) <= 0.05) AS n_within_5pct
FROM day_stats s
JOIN base b ON b.area_id = s.area_id AND b.instance_date = s.instance_date
GROUP BY s.area_id, s.instance_date, s.n, s.median_ppsqm
HAVING COUNT(*) FILTER (WHERE ABS(b.meter_sale_price / s.median_ppsqm - 1) <= 0.05) >= 0.8 * s.n;
ALTER TABLE analytics.bulk_days ADD PRIMARY KEY (area_id, instance_date);

-- 2. Fact view
CREATE VIEW analytics.fact_sales AS
SELECT t.transaction_id, t.instance_date,
       EXTRACT(YEAR FROM t.instance_date)::int          AS sale_year,
       DATE_TRUNC('month', t.instance_date)::date       AS sale_month,
       t.area_id, t.project_number,
       t.property_type, t.property_sub_type, t.property_usage, t.reg_type, t.sales_segment,
       t.bedrooms, t.has_parking, t.nearest_metro,
       (t.nearest_metro IS NOT NULL)                    AS has_metro,
       t.procedure_area, t.actual_worth, t.meter_sale_price,
       t.price_flag, t.residential_benchmark_ok,
       (b.area_id IS NOT NULL)                          AS bulk_flag,
       (t.residential_benchmark_ok AND b.area_id IS NULL) AS analysis_ok,
       t.has_project, t.project_matched
FROM clean.transactions t
LEFT JOIN analytics.bulk_days b
  ON b.area_id = t.area_id AND b.instance_date = t.instance_date
 AND t.residential_benchmark_ok AND t.property_type = 'Unit' AND t.sales_segment = 'Ready resale'
WHERE t.trans_group_id = 1 AND t.instance_date IS NOT NULL;

-- 3. Area-year price summary
CREATE TABLE analytics.area_year_price AS
SELECT area_id, sale_year, sales_segment,
       COUNT(*) AS sales,
       PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY meter_sale_price) AS p25_ppsqm,
       PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY meter_sale_price) AS median_ppsqm,
       PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY meter_sale_price) AS p75_ppsqm,
       (COUNT(*) >= 30) AS meets_min_sales
FROM analytics.fact_sales
WHERE analysis_ok AND property_type = 'Unit'
  AND sales_segment IN ('Ready resale', 'Off-plan sale', 'Delayed Sell')
  AND sale_year BETWEEN 2015 AND 2026
GROUP BY area_id, sale_year, sales_segment;
ALTER TABLE analytics.area_year_price ADD PRIMARY KEY (area_id, sale_year, sales_segment);