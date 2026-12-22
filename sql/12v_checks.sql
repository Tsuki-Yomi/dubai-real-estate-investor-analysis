-- A. completion_date vs planned end (finished projects)
SELECT COUNT(*) AS finished_with_dates,
       COUNT(*) FILTER (WHERE completion_date = end_date) AS same_as_end,
       COUNT(*) FILTER (WHERE completion_date < end_date) AS earlier_than_end,
       COUNT(*) FILTER (WHERE completion_date > end_date) AS later_than_end,
       PERCENTILE_CONT(ARRAY[0.1,0.25,0.75,0.9]) WITHIN GROUP (ORDER BY completion_date - end_date) AS days_p10_p25_p75_p90
FROM clean.projects
WHERE project_status = 'FINISHED' AND completion_date IS NOT NULL AND end_date IS NOT NULL;

-- A2. Placeholder dates (first of the month)?
SELECT COUNT(start_date) AS start_filled,
       COUNT(*) FILTER (WHERE EXTRACT(DAY FROM start_date) = 1) AS start_on_day1,
       COUNT(end_date) AS end_filled,
       COUNT(*) FILTER (WHERE EXTRACT(DAY FROM end_date) = 1) AS end_on_day1,
       COUNT(completion_date) AS completion_filled,
       COUNT(*) FILTER (WHERE EXTRACT(DAY FROM completion_date) = 1) AS completion_on_day1
FROM clean.projects;

-- B. Lease-to-own pairing on the transaction_id sequence
SELECT COUNT(*) AS id_pairs,
       COUNT(*) FILTER (WHERE a.instance_date = b.instance_date)   AS same_date,
       COUNT(*) FILTER (WHERE a.area_id = b.area_id)               AS same_area,
       COUNT(*) FILTER (WHERE a.procedure_area = b.procedure_area) AS same_size,
       COUNT(*) FILTER (WHERE a.actual_worth = b.actual_worth)     AS same_price
FROM clean.transactions a
JOIN clean.transactions b
  ON a.procedure_id = b.procedure_id
 AND SPLIT_PART(a.transaction_id,'-',3) = SPLIT_PART(b.transaction_id,'-',3)
 AND SPLIT_PART(a.transaction_id,'-',4) = SPLIT_PART(b.transaction_id,'-',4)
WHERE a.trans_group_id = 1 AND b.trans_group_id = 2
  AND a.procedure_id IN (107,110,361,371,715,814);

-- C. Median price per sqm by usage (benchmark rows before the residential filter)
SELECT property_usage, property_type, COUNT(*) AS n,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS median_ppsqm
FROM clean.transactions WHERE price_benchmark_ok
GROUP BY 1, 2 ORDER BY n DESC;

-- C2. Rows kept by the residential filter
SELECT COUNT(*) FILTER (WHERE residential_benchmark_ok) AS residential_benchmark_rows,
       COUNT(*) FILTER (WHERE price_benchmark_ok)       AS benchmark_rows
FROM clean.transactions;