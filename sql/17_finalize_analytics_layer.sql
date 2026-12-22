-- 1. Bulk days (ready resale, residential units)
DROP TABLE IF EXISTS analytics.bulk_days;
CREATE TABLE analytics.bulk_days AS
SELECT area_id, instance_date, COUNT(*) AS n,
       MIN(meter_sale_price) AS min_ppsqm, MAX(meter_sale_price) AS max_ppsqm
FROM clean.transactions
WHERE trans_group_id = 1 AND residential_benchmark_ok AND property_type = 'Unit'
  AND sales_segment = 'Ready resale' AND instance_date IS NOT NULL
GROUP BY area_id, instance_date
HAVING COUNT(*) >= 10
   AND (MAX(meter_sale_price) - MIN(meter_sale_price))
       / PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) < 0.10;
ALTER TABLE analytics.bulk_days ADD PRIMARY KEY (area_id, instance_date);

-- 2. Fact view with bulk_flag and analysis_ok
DROP VIEW IF EXISTS analytics.fact_sales;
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

-- 3. Area-year price summary without bulk rows
DROP TABLE IF EXISTS analytics.area_year_price;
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

-- 4. Delivery view replaces the pace view
DROP VIEW IF EXISTS analytics.project_pace;
DROP VIEW IF EXISTS analytics.project_delivery;
CREATE VIEW analytics.project_delivery AS
SELECT project_id, area_id, project_status, percent_completed, start_date, end_date, no_of_units,
       (project_status IN ('ACTIVE','NOT_STARTED','PENDING','CONDITIONAL_ACTIVATING')
        AND end_date < DATE '2026-11-03') AS is_overdue,
       CASE WHEN project_status IN ('ACTIVE','NOT_STARTED','PENDING','CONDITIONAL_ACTIVATING')
             AND end_date < DATE '2026-11-03'
            THEN (DATE '2026-11-03' - end_date) END AS days_overdue
FROM analytics.dim_project
WHERE NOT date_order_issue AND NOT status_pct_conflict AND end_date IS NOT NULL;

-- 5. Area dimension with community names (mapping from my own knowledge: verify before publishing)
DROP VIEW IF EXISTS analytics.dim_area;
CREATE VIEW analytics.dim_area AS
SELECT a.area_id, a.area_name, COALESCE(m.community_name, a.area_name) AS community_name
FROM clean.areas a
LEFT JOIN (VALUES
  ('Marsa Dubai', 'Dubai Marina'),
  ('Burj Khalifa', 'Downtown Dubai'),
  ('Al Barsha South Fourth', 'Jumeirah Village Circle'),
  ('Hadaeq Sheikh Mohammed Bin Rashid', 'Dubai Hills Estate'),
  ('Madinat Al Mataar', 'Dubai South'),
  ('Al Thanyah Fifth', 'Jumeirah Lakes Towers'),
  ('Al Barsha South Fifth', 'Arjan'),
  ('Dubai Investment Park First', 'Dubai Investment Park'),
  ('Dubai Investment Park Second', 'Dubai Investment Park')
) AS m(area_name, community_name) ON m.area_name = a.area_name;