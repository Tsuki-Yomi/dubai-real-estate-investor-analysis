-- Query #1 - Checking blanks in key columns:
SELECT
 COUNT(*) FILTER (WHERE NULLIF(TRIM(actual_worth),'') IS NULL) AS actual_worth_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(meter_sale_price),'') IS NULL) AS meter_price_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(procedure_area),'') IS NULL) AS area_sqm_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(area_id),'') IS NULL) AS area_id_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(property_type_en),'') IS NULL) AS prop_type_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(property_sub_type_en),'') IS NULL) AS sub_type_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(reg_type_en),'') IS NULL) AS reg_type_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(rooms_en),'') IS NULL) AS rooms_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(building_name_en),'') IS NULL) AS building_blank,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(nearest_metro_en),'') IS NULL) AS metro_blank
FROM staging.transactions_raw;