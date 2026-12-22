-- A. The duplicated procedures
SELECT NULLIF(TRIM(procedure_id),'')::numeric::int AS procedure_id,
       NULLIF(TRIM(group_id),'')::numeric::int AS group_id,
       is_pre_registration, name_en
FROM staging.lookup_procedures_raw
WHERE NULLIF(TRIM(procedure_id),'')::numeric IN (
      SELECT NULLIF(TRIM(procedure_id),'')::numeric
      FROM staging.lookup_procedures_raw
      GROUP BY 1 HAVING COUNT(*) > 1)
ORDER BY 1, 2;

-- B. Is group_id + procedure_id unique?
SELECT COUNT(*) AS rows_,
       COUNT(DISTINCT (NULLIF(TRIM(group_id),'')::numeric,
                       NULLIF(TRIM(procedure_id),'')::numeric)) AS distinct_pairs
FROM staging.lookup_procedures_raw;

-- C. How transactions use those duplicated IDs
SELECT trans_group_id, NULLIF(TRIM(procedure_id),'')::numeric::int AS procedure_id,
       TRIM(procedure_name_en) AS procedure_name, COUNT(*) AS n
FROM staging.transactions_raw
WHERE NULLIF(TRIM(procedure_id),'')::numeric IN (
      SELECT NULLIF(TRIM(procedure_id),'')::numeric
      FROM staging.lookup_procedures_raw
      GROUP BY 1 HAVING COUNT(*) > 1)
GROUP BY 1, 2, 3
ORDER BY 2, 1, 4 DESC;

-- D. The two "Mushrif" areas
SELECT 'transactions' AS src, NULLIF(TRIM(area_id),'')::numeric::int AS area_id,
       area_name_ar, COUNT(*) AS n
FROM staging.transactions_raw WHERE area_name_en = 'Mushrif' GROUP BY 2, 3
UNION ALL
SELECT 'projects', NULLIF(TRIM(area_id),'')::numeric::int, area_name_ar, COUNT(*)
FROM staging.projects_raw WHERE area_name_en = 'Mushrif' GROUP BY 2, 3
ORDER BY 1, 2;

-- D2. What kind of properties each Mushrif ID holds
SELECT NULLIF(TRIM(area_id),'')::numeric::int AS area_id, master_project_en,
       property_type_en, COUNT(*) AS n
FROM staging.transactions_raw WHERE area_name_en = 'Mushrif'
GROUP BY 1, 2, 3 ORDER BY 1, 4 DESC;

-- E. Other area names that may be the same area under different IDs
--    (compares names ignoring case, spaces and punctuation)
SELECT LOWER(REGEXP_REPLACE(area_name_en, '[^A-Za-z0-9]', '', 'g')) AS name_key,
       COUNT(DISTINCT NULLIF(TRIM(area_id),'')::numeric) AS ids,
       STRING_AGG(DISTINCT area_name_en || ' [' || TRIM(area_id) || ']', ' | ') AS variants
FROM (SELECT area_id, area_name_en FROM staging.transactions_raw
      UNION
      SELECT area_id, area_name_en FROM staging.projects_raw) x
GROUP BY 1
HAVING COUNT(DISTINCT NULLIF(TRIM(area_id),'')::numeric) > 1;