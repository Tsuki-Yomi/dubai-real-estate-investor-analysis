-- A. Small areas
SELECT property_type_en, COUNT(*) AS total,
  COUNT(*) FILTER (WHERE procedure_area::numeric < 5)  AS area_lt_5,
  COUNT(*) FILTER (WHERE procedure_area::numeric < 10) AS area_lt_10,
  COUNT(*) FILTER (WHERE procedure_area::numeric < 15) AS area_lt_15,
  COUNT(*) FILTER (WHERE procedure_area::numeric < 20) AS area_lt_20
FROM staging.transactions_raw
WHERE trans_group_id = '1'
  AND TRIM(procedure_name_en) IN ('Sell','Sell - Pre registration','Delayed Sell')
  AND property_type_en IN ('Unit','Villa')
GROUP BY 1;

-- B. Low total prices
SELECT property_type_en,
  COUNT(*) FILTER (WHERE actual_worth::numeric < 1000)   AS worth_lt_1k,
  COUNT(*) FILTER (WHERE actual_worth::numeric < 10000)  AS worth_lt_10k,
  COUNT(*) FILTER (WHERE actual_worth::numeric < 50000)  AS worth_lt_50k,
  COUNT(*) FILTER (WHERE actual_worth::numeric < 100000) AS worth_lt_100k
FROM staging.transactions_raw
WHERE trans_group_id = '1'
  AND TRIM(procedure_name_en) IN ('Sell','Sell - Pre registration','Delayed Sell')
  AND property_type_en IN ('Unit','Villa')
GROUP BY 1;

-- C. Extreme price per sqm
SELECT property_type_en,
  COUNT(*) FILTER (WHERE meter_sale_price::numeric > 0 AND meter_sale_price::numeric < 1000) AS ppsqm_lt_1k,
  COUNT(*) FILTER (WHERE meter_sale_price::numeric > 100000) AS ppsqm_gt_100k,
  COUNT(*) FILTER (WHERE meter_sale_price::numeric > 200000) AS ppsqm_gt_200k
FROM staging.transactions_raw
WHERE trans_group_id = '1'
  AND TRIM(procedure_name_en) IN ('Sell','Sell - Pre registration','Delayed Sell')
  AND property_type_en IN ('Unit','Villa')
GROUP BY 1;