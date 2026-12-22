-- Query 1 - Volume by year and transaction type (explains the spikes):
SELECT yr,
 COUNT(*) FILTER (WHERE trans_group_id = '1') AS sales,
 COUNT(*) FILTER (WHERE trans_group_id = '2') AS mortgages,
 COUNT(*) FILTER (WHERE trans_group_id = '3') AS gifts
FROM (SELECT trans_group_id,
        EXTRACT(YEAR FROM CASE WHEN instance_date ~ '^\d{4}-\d{2}-\d{2}$'
          THEN TO_DATE(instance_date,'YYYY-MM-DD')
          ELSE TO_DATE(instance_date,'DD/MM/YYYY') END)::int AS yr
      FROM staging.transactions_raw) x
WHERE yr >= 2005
GROUP BY yr ORDER BY yr;

-- Query 2 - Price-per-sqm percentiles for units in the three core 
-- procedures (this sets the outlier thresholds):
SELECT PERCENTILE_CONT(ARRAY[0.001,0.01,0.05,0.5,0.95,0.99,0.999])
       WITHIN GROUP (ORDER BY meter_sale_price::numeric) AS percentiles
FROM staging.transactions_raw
WHERE trans_group_id = '1' AND property_type_en = 'Unit'
  AND procedure_name_en IN ('Sell','Sell - Pre registration','Delayed Sell')
  AND meter_sale_price::numeric > 0;

-- Query 3 - The odd rows (the 3 mismatches and the 7 zero-price rows):
SELECT transaction_id, procedure_name_en, property_type_en, actual_worth, procedure_area, meter_sale_price
FROM staging.transactions_raw
WHERE trans_group_id = '1'
  AND (meter_sale_price::numeric = 0
       OR ABS(meter_sale_price::numeric - actual_worth::numeric / procedure_area::numeric) > 1);

-- Query 4 - Which procedures are off-plan? 
-- Goal: count Sales rows by procedure and registration type.
SELECT procedure_name_en, reg_type_en, COUNT(*)
FROM staging.transactions_raw 
WHERE trans_group_id = '1'
GROUP BY 1, 2
ORDER BY 1, 2;

-- Query 5 - Project statuses:
SELECT project_status, COUNT(*),
       MIN(NULLIF(percent_completed,'')::numeric) AS min_pct,
       MAX(NULLIF(percent_completed,'')::numeric) AS max_pct
FROM staging.projects_raw GROUP BY 1 ORDER BY 2 DESC;

-- Query 6 - Does each area_id map to one English name? 
-- Goal: list any area ID with more than one name. I expect zero rows.
SELECT area_id, COUNT(DISTINCT area_name_en) AS names
FROM staging.transactions_raw
GROUP BY 1 
HAVING COUNT(DISTINCT area_name_en) > 1;



SELECT transaction_id,
	   instance_date::date, 
	   actual_worth::numeric,
	   meter_sale_price::numeric
FROM
	staging.transactions_raw
LIMIT 20;	