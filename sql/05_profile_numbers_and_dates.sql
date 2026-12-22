-- Query 1 - Rows by year (shows the bad dates and the volume trend):
SELECT EXTRACT(YEAR FROM d)::int AS yr, COUNT(*)
FROM (SELECT CASE WHEN instance_date ~ '^\d{4}-\d{2}-\d{2}$'
                  THEN TO_DATE(instance_date,'YYYY-MM-DD')
                  ELSE TO_DATE(instance_date,'DD/MM/YYYY') END AS d
      FROM staging.transactions_raw) x
GROUP BY 1 ORDER BY 1;

-- Query 2 - Are the numeric columns really numeric?
SELECT
 COUNT(*) FILTER (WHERE actual_worth !~ '^-?[0-9]+(\.[0-9]+)?$') AS bad_worth,
 COUNT(*) FILTER (WHERE meter_sale_price !~ '^-?[0-9]+(\.[0-9]+)?$') AS bad_meter_price,
 COUNT(*) FILTER (WHERE procedure_area !~ '^-?[0-9]+(\.[0-9]+)?$') AS bad_area
FROM staging.transactions_raw;

-- Query 3 - Zeros and ranges by group:
SELECT trans_group_en, COUNT(*) AS n,
 COUNT(*) FILTER (WHERE actual_worth::numeric = 0) AS zero_worth,
 COUNT(*) FILTER (WHERE procedure_area::numeric = 0) AS zero_area,
 COUNT(*) FILTER (WHERE meter_sale_price::numeric = 0) AS zero_meter_price,
 MIN(actual_worth::numeric) AS min_worth,
 PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY actual_worth::numeric) AS median_worth,
 MAX(actual_worth::numeric) AS max_worth
FROM staging.transactions_raw GROUP BY 1;

-- Query 4 - Does meter_sale_price equal = price/area?
SELECT COUNT(*) AS rows_checked,
 COUNT(*) FILTER (WHERE ABS(meter_sale_price::numeric - actual_worth::numeric/procedure_area::numeric) > 1) AS mismatched
FROM staging.transactions_raw
WHERE trans_group_id = '1' AND procedure_area::numeric > 0;

-- Query 5 - Median price per sqm by procedure (this tests whether the 
-- smaller Sales procedures look like ordinary sales):
SELECT procedure_name_en, COUNT(*) AS n,
 PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price::numeric) AS median_price_per_sqm
FROM staging.transactions_raw
WHERE trans_group_id = '1' AND property_type_en = 'Unit' AND meter_sale_price::numeric > 0
GROUP BY 1 ORDER BY n DESC;

-- Query 6 - Which transactions have no project number?
SELECT reg_type_en, property_type_en,
 COUNT(*) FILTER (WHERE NULLIF(project_number,'') IS NULL) AS no_project,
 COUNT(*) AS total
FROM staging.transactions_raw GROUP BY 1, 2 ORDER BY 1, 2;