-- 1. Is procedure_id unique in the lookup? (rows_ should equal distinct_ids)
SELECT COUNT(*) AS rows_,
       COUNT(DISTINCT NULLIF(TRIM(procedure_id),'')::numeric) AS distinct_ids
FROM staging.lookup_procedures_raw;

-- 2. Transactions whose procedure_id is missing from the lookup (expect 0)
SELECT COUNT(*) AS rows_without_lookup
FROM staging.transactions_raw t
WHERE NOT EXISTS (SELECT 1 FROM staging.lookup_procedures_raw p
                  WHERE NULLIF(TRIM(p.procedure_id),'')::numeric = NULLIF(TRIM(t.procedure_id),'')::numeric);

-- 3. Do the group and procedure parts of transaction_id match the columns? (group_proc_match should equal rows_)
SELECT COUNT(*) AS rows_,
  COUNT(*) FILTER (WHERE CASE WHEN transaction_id ~ '^[0-9]+-[0-9]+-[0-9]{4}-[0-9]+$'
        THEN SPLIT_PART(transaction_id,'-',1)::int = trans_group_id::numeric::int
         AND SPLIT_PART(transaction_id,'-',2)::int = NULLIF(TRIM(procedure_id),'')::numeric::int
        ELSE FALSE END) AS group_proc_match,
  COUNT(*) FILTER (WHERE transaction_id !~ '^[0-9]+-[0-9]+-[0-9]{4}-[0-9]+$') AS unexpected_format
FROM staging.transactions_raw;

-- 4. Does any area_id carry more than one name across both tables? (expect 0 rows)
SELECT NULLIF(TRIM(area_id),'')::numeric AS area_id, COUNT(DISTINCT area_name_en) AS names
FROM (SELECT area_id, area_name_en FROM staging.transactions_raw
      UNION ALL SELECT area_id, area_name_en FROM staging.projects_raw) x
GROUP BY 1 HAVING COUNT(DISTINCT area_name_en) > 1;

-- 5. Does any identical area name map to more than one area_id? (expect 0 rows)
SELECT area_name_en, COUNT(DISTINCT NULLIF(TRIM(area_id),'')::numeric) AS ids
FROM (SELECT area_id, area_name_en FROM staging.transactions_raw
      UNION ALL SELECT area_id, area_name_en FROM staging.projects_raw) x
GROUP BY 1 HAVING COUNT(DISTINCT NULLIF(TRIM(area_id),'')::numeric) > 1;

-- 6. Date formats in Projects (expect only ISO and blank)
SELECT 'start' AS col,
       CASE WHEN project_start_date ~ '^\d{4}-\d{2}-\d{2}$' THEN 'ISO'
            WHEN NULLIF(TRIM(project_start_date),'') IS NULL THEN 'blank' ELSE 'other' END AS pattern,
       COUNT(*) AS n
FROM staging.projects_raw GROUP BY 2
UNION ALL
SELECT 'end',
       CASE WHEN project_end_date ~ '^\d{4}-\d{2}-\d{2}$' THEN 'ISO'
            WHEN NULLIF(TRIM(project_end_date),'') IS NULL THEN 'blank' ELSE 'other' END,
       COUNT(*) FROM staging.projects_raw GROUP BY 2
UNION ALL
SELECT 'completion',
       CASE WHEN completion_date ~ '^\d{4}-\d{2}-\d{2}$' THEN 'ISO'
            WHEN NULLIF(TRIM(completion_date),'') IS NULL THEN 'blank' ELSE 'other' END,
       COUNT(*) FROM staging.projects_raw GROUP BY 2
UNION ALL
SELECT 'cancellation',
       CASE WHEN cancellation_date ~ '^\d{4}-\d{2}-\d{2}$' THEN 'ISO'
            WHEN NULLIF(TRIM(cancellation_date),'') IS NULL THEN 'blank' ELSE 'other' END,
       COUNT(*) FROM staging.projects_raw GROUP BY 2
ORDER BY 1, 2;