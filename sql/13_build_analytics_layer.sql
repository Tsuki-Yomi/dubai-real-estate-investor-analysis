CREATE SCHEMA IF NOT EXISTS analytics;

-- Dimensions
DROP VIEW IF EXISTS analytics.dim_area;
CREATE VIEW analytics.dim_area AS
SELECT area_id, area_name FROM clean.areas;

DROP VIEW IF EXISTS analytics.dim_date;
CREATE VIEW analytics.dim_date AS
SELECT g.d::date                                   AS date,
       EXTRACT(YEAR FROM g.d)::int                 AS year,
       EXTRACT(QUARTER FROM g.d)::int              AS quarter,
       EXTRACT(MONTH FROM g.d)::int                AS month_number,
       TO_CHAR(g.d, 'Mon')                         AS month_name,
       DATE_TRUNC('month', g.d)::date              AS month_start,
       (EXTRACT(YEAR FROM g.d) = EXTRACT(YEAR FROM m.max_d)) AS is_partial_year
FROM GENERATE_SERIES(DATE '1960-01-01', DATE '2028-12-31', INTERVAL '1 day') AS g(d)
CROSS JOIN (SELECT MAX(instance_date) AS max_d FROM clean.transactions) m;

DROP VIEW IF EXISTS analytics.dim_project;
CREATE VIEW analytics.dim_project AS
SELECT p.project_id, p.project_number, p.area_id, p.project_status, p.percent_completed,
       p.start_date, p.end_date, p.completion_date,
       p.no_of_units, p.no_of_villas, p.no_of_buildings,
       p.status_pct_conflict, p.date_order_issue,
       'Developer ' || LPAD(d.dev_rank::text, 3, '0') AS developer_label
FROM clean.projects p
LEFT JOIN (SELECT developer_id,
                  DENSE_RANK() OVER (ORDER BY COUNT(*) DESC, developer_id) AS dev_rank
           FROM clean.projects
           WHERE developer_id IS NOT NULL
           GROUP BY developer_id) d
  ON d.developer_id = p.developer_id;

-- Fact: every Sales-group transaction with a valid date, flags included
DROP VIEW IF EXISTS analytics.fact_sales;
CREATE VIEW analytics.fact_sales AS
SELECT transaction_id,
       instance_date,
       EXTRACT(YEAR FROM instance_date)::int          AS sale_year,
       DATE_TRUNC('month', instance_date)::date       AS sale_month,
       area_id, project_number,
       property_type, property_sub_type, property_usage, reg_type, sales_segment,
       bedrooms, has_parking, nearest_metro,
       (nearest_metro IS NOT NULL)                    AS has_metro,
       procedure_area, actual_worth, meter_sale_price,
       price_flag, residential_benchmark_ok, has_project, project_matched
FROM clean.transactions
WHERE trans_group_id = 1 AND instance_date IS NOT NULL;

-- Area-year price summary (residential units, three segments)
DROP TABLE IF EXISTS analytics.area_year_price;
CREATE TABLE analytics.area_year_price AS
SELECT area_id, sale_year, sales_segment,
       COUNT(*) AS sales,
       PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY meter_sale_price) AS p25_ppsqm,
       PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY meter_sale_price) AS median_ppsqm,
       PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY meter_sale_price) AS p75_ppsqm,
       (COUNT(*) >= 30) AS meets_min_sales
FROM analytics.fact_sales
WHERE residential_benchmark_ok
  AND property_type = 'Unit'
  AND sales_segment IN ('Ready resale', 'Off-plan sale', 'Delayed Sell')
  AND sale_year BETWEEN 2015 AND 2026
GROUP BY area_id, sale_year, sales_segment;

ALTER TABLE analytics.area_year_price ADD PRIMARY KEY (area_id, sale_year, sales_segment);