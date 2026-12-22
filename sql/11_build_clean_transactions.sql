-- Stage 1: typed and standardized columns
DROP TABLE IF EXISTS clean.transactions_typed;
CREATE TABLE clean.transactions_typed AS
WITH s AS (
  SELECT *,
    CASE WHEN instance_date ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(instance_date,'YYYY-MM-DD')
         WHEN instance_date ~ '^\d{2}/\d{2}/\d{4}$' THEN TO_DATE(instance_date,'DD/MM/YYYY') END AS d_parsed
  FROM staging.transactions_raw
)
SELECT
  TRIM(transaction_id)                                          AS transaction_id,
  NULLIF(TRIM(trans_group_id),'')::numeric::int                 AS trans_group_id,
  NULLIF(TRIM(procedure_id),'')::numeric::int                   AS procedure_id,
  TRIM(procedure_name_en)                                       AS procedure_name,
  CASE WHEN EXTRACT(YEAR FROM d_parsed) >= 1900 THEN d_parsed END AS instance_date,
  (d_parsed IS NOT NULL AND EXTRACT(YEAR FROM d_parsed) < 1900) AS date_invalid,
  CASE WHEN NULLIF(TRIM(area_id),'')::numeric::int = 420 THEN 404
       ELSE NULLIF(TRIM(area_id),'')::numeric::int END          AS area_id,
  NULLIF(TRIM(project_number),'')::numeric::int                 AS project_number,
  NULLIF(TRIM(property_type_en),'')                             AS property_type,
  NULLIF(TRIM(property_sub_type_en),'')                         AS property_sub_type,
  CASE WHEN TRIM(property_usage_en) = 'أخرى' THEN 'Other'
       ELSE NULLIF(TRIM(property_usage_en),'') END              AS property_usage,
  NULLIF(TRIM(reg_type_en),'')                                  AS reg_type,
  CASE WHEN TRIM(rooms_en) ~ '^[0-9]+ B/R$' THEN SPLIT_PART(TRIM(rooms_en),' ',1)::int
       WHEN UPPER(TRIM(rooms_en)) = 'STUDIO' THEN 0 END         AS bedrooms,
  CASE WHEN NULLIF(TRIM(rooms_en),'') IS NULL THEN NULL
       WHEN TRIM(rooms_en) ~ '^[0-9]+ B/R$' OR UPPER(TRIM(rooms_en)) = 'STUDIO' THEN NULL
       ELSE INITCAP(TRIM(rooms_en)) END                         AS unit_kind,
  NULLIF(TRIM(building_name_en),'')                             AS building_name,
  NULLIF(TRIM(master_project_en),'')                            AS master_project,
  NULLIF(TRIM(nearest_metro_en),'')                             AS nearest_metro,
  NULLIF(TRIM(nearest_mall_en),'')                              AS nearest_mall,
  NULLIF(TRIM(nearest_landmark_en),'')                          AS nearest_landmark,
  (NULLIF(TRIM(has_parking),'')::numeric::int = 1)              AS has_parking,
  NULLIF(TRIM(actual_worth),'')::numeric                        AS actual_worth,
  NULLIF(TRIM(procedure_area),'')::numeric                      AS procedure_area,
  NULLIF(TRIM(meter_sale_price),'')::numeric                    AS meter_sale_price,
  NULLIF(TRIM(meter_rent_price),'')::numeric                    AS meter_rent_price,
  NULLIF(TRIM(rent_value),'')::numeric                          AS rent_value,
  NULLIF(TRIM(no_of_parties_role_1),'')::numeric::int           AS parties_role_1,
  NULLIF(TRIM(no_of_parties_role_2),'')::numeric::int           AS parties_role_2,
  NULLIF(TRIM(no_of_parties_role_3),'')::numeric::int           AS parties_role_3
FROM s;

-- Stage 2: segments, flags and project links
DROP TABLE IF EXISTS clean.transactions;
CREATE TABLE clean.transactions AS
WITH base AS (
  SELECT t.*,
    CASE WHEN trans_group_id = 1 THEN
      CASE procedure_name WHEN 'Sell - Pre registration' THEN 'Off-plan sale'
                          WHEN 'Sell'                    THEN 'Ready resale'
                          WHEN 'Delayed Sell'            THEN 'Delayed Sell'
                          ELSE 'Other sales procedure' END
    END AS sales_segment,
    CASE WHEN trans_group_id = 1 AND (actual_worth < 10000 OR meter_sale_price = 0) THEN 'token_value'
         WHEN trans_group_id = 1 AND ((property_type IN ('Unit','Villa') AND procedure_area < 10)
                                   OR (property_type IN ('Land','Building') AND procedure_area < 1)) THEN 'tiny_area'
    END AS price_flag_hard
  FROM clean.transactions_typed t
),
cut AS (
  SELECT property_type, sales_segment,
         PERCENTILE_CONT(0.001) WITHIN GROUP (ORDER BY meter_sale_price) AS p_low,
         PERCENTILE_CONT(0.999) WITHIN GROUP (ORDER BY meter_sale_price) AS p_high
  FROM base
  WHERE sales_segment IN ('Off-plan sale','Ready resale','Delayed Sell')
    AND property_type IN ('Unit','Villa')
    AND price_flag_hard IS NULL AND meter_sale_price > 0
  GROUP BY 1, 2
),
flagged AS (
  SELECT b.*,
    COALESCE(b.price_flag_hard,
      CASE WHEN c.p_low IS NOT NULL
            AND (b.meter_sale_price < c.p_low OR b.meter_sale_price > c.p_high)
           THEN 'extreme_price' END) AS price_flag
  FROM base b
  LEFT JOIN cut c ON c.property_type = b.property_type AND c.sales_segment = b.sales_segment
)
SELECT f.*,
  COALESCE(f.sales_segment IN ('Off-plan sale','Ready resale','Delayed Sell')
           AND f.property_type IN ('Unit','Villa')
           AND f.price_flag IS NULL, FALSE)                              AS price_benchmark_ok,
		   
  -- residential_benchmark_ok column edit added so that a rebuild from scratch includes the residential flag 
  COALESCE(f.sales_segment IN ('Off-plan sale','Ready resale','Delayed Sell')
           AND f.property_type IN ('Unit','Villa')
           AND f.price_flag IS NULL
           AND f.property_usage = 'Residential', FALSE)                  AS residential_benchmark_ok,
  -- edit done here
  
  (f.trans_group_id = 2 AND f.procedure_id IN (107,110,361,371,715,814)) AS is_lto_mirror,
  (f.project_number IS NOT NULL)                                         AS has_project,
  EXISTS (SELECT 1 FROM clean.projects p WHERE p.project_number = f.project_number) AS project_matched
FROM flagged f;

ALTER TABLE clean.transactions DROP COLUMN price_flag_hard;
ALTER TABLE clean.transactions ADD PRIMARY KEY (transaction_id);
CREATE INDEX ix_tx_area    ON clean.transactions (area_id);
CREATE INDEX ix_tx_date    ON clean.transactions (instance_date);
CREATE INDEX ix_tx_project ON clean.transactions (project_number);
ANALYZE clean.transactions;
DROP TABLE clean.transactions_typed;

