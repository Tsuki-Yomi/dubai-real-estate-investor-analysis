-- Validation steps below, to be run seperately: 
-- 1. Flag and link counts
SELECT COUNT(*) AS rows_,
  COUNT(*) FILTER (WHERE date_invalid)                    AS invalid_dates,
  COUNT(*) FILTER (WHERE price_flag = 'token_value')      AS token_value,
  COUNT(*) FILTER (WHERE price_flag = 'tiny_area')        AS tiny_area,
  COUNT(*) FILTER (WHERE price_flag = 'extreme_price')    AS extreme_price,
  COUNT(*) FILTER (WHERE price_benchmark_ok)              AS benchmark_ok,
  COUNT(*) FILTER (WHERE is_lto_mirror)                   AS lto_mirror,
  COUNT(*) FILTER (WHERE has_project)                     AS has_project,
  COUNT(*) FILTER (WHERE project_matched)                 AS project_matched
FROM clean.transactions;

-- 2. Rows by transaction group (should match staging: 1,386,564 / 358,770 / 68,102)
SELECT trans_group_id, COUNT(*) FROM clean.transactions GROUP BY 1 ORDER BY 1;

-- 3. Median price per sqm by segment (should be close to 17.8k / 10.9k / 14.3k for units)
SELECT sales_segment, property_type, COUNT(*) AS n,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price) AS median_ppsqm
FROM clean.transactions WHERE price_benchmark_ok
GROUP BY 1, 2 ORDER BY 1, 2;

-- 4. What kinds of units are flagged as tiny?
SELECT property_sub_type, COUNT(*) FROM clean.transactions
WHERE price_flag = 'tiny_area' AND property_type = 'Unit'
GROUP BY 1 ORDER BY 2 DESC;