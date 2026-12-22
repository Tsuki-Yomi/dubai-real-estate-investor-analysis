-- 1. Fact rows (expect about 1,386,5xx; benchmark rows about 1,054,789)
SELECT COUNT(*) AS rows_,
       COUNT(*) FILTER (WHERE residential_benchmark_ok) AS residential_benchmark_rows,
       MIN(instance_date) AS first_date, MAX(instance_date) AS last_date
FROM analytics.fact_sales;

-- 2. The medians must reproduce profiling (Unit 906,820 rows / 15,199.765; Villa 147,969 / 9,436.7)
SELECT property_type, COUNT(*) AS n,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS median_ppsqm
FROM analytics.fact_sales WHERE residential_benchmark_ok GROUP BY 1;

-- 3. Every fact row has an area (expect 0)
SELECT COUNT(*) AS orphan_rows
FROM analytics.fact_sales f LEFT JOIN analytics.dim_area a USING (area_id)
WHERE a.area_id IS NULL;

-- 4. Areas and projects (expect 258 and 3,474)
SELECT (SELECT COUNT(*) FROM analytics.dim_area) AS areas,
       (SELECT COUNT(*) FROM analytics.dim_project) AS projects,
       (SELECT COUNT(DISTINCT developer_label) FROM analytics.dim_project) AS developer_labels;

-- 5. Calendar (expect 2026 as the only partial year)
SELECT MIN(date) AS first_day, MAX(date) AS last_day, COUNT(*) AS days,
       STRING_AGG(DISTINCT year::text, ',') FILTER (WHERE is_partial_year) AS partial_years
FROM analytics.dim_date;

-- 6. How many area-years qualify, by segment
SELECT sales_segment, COUNT(*) AS area_years, COUNT(*) FILTER (WHERE meets_min_sales) AS with_30_plus_sales
FROM analytics.area_year_price GROUP BY 1 ORDER BY 1;