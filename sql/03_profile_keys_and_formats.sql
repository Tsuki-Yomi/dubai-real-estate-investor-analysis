-- Query #0 - Checking if arabic text is displaying correctly
SELECT * FROM staging.transactions_raw LIMIT 5;


-- Query #1 - Checking if the primary key transaction_id column is completely
-- unique
SELECT COUNT(*) AS total_rows,
	   COUNT(DISTINCT transaction_id) AS distinct_ids,
	   COUNT(*) FILTER (WHERE transaction_id IS NULL OR transaction_id = '') AS missing_ids
	   FROM staging.transactions_raw;


-- Query #2 - Checking if the project keys unqiue, and if they are all numeric
SELECT COUNT(*) AS rows_, COUNT(DISTINCT project_number) AS distinct_project_numbers,
       COUNT(DISTINCT project_id) AS distinct_project_ids
FROM staging.projects_raw;

SELECT COUNT(*) FILTER (WHERE project_number !~ '^[0-9]+(\.[0-9]+)?$') AS non_numeric_in_transactions
FROM staging.transactions_raw
WHERE project_number IS NOT NULL AND project_number <> '';


-- Query #3 - Checking how much of transactions match a project
SELECT COUNT(*) AS total_rows,
       COUNT(*) FILTER (WHERE NULLIF(t.project_number, '') IS NOT NULL) AS rows_with_project_no,
       COUNT(*) FILTER (WHERE p.pn IS NOT NULL) AS rows_matched
FROM staging.transactions_raw t
LEFT JOIN (SELECT DISTINCT NULLIF(project_number, '')::numeric AS pn
           FROM staging.projects_raw) p
  ON NULLIF(t.project_number, '')::numeric = p.pn;


-- Query #4 - What is in each transaction group?
SELECT trans_group_en, trans_group_id, COUNT(*)
FROM staging.transactions_raw
GROUP BY 1, 2 ORDER BY 3 DESC;


-- Query #5 - What data formats exists?
SELECT CASE
         WHEN instance_date ~ '^\d{4}-\d{2}-\d{2}$' THEN 'YYYY-MM-DD'
         WHEN instance_date ~ '^\d{2}/\d{2}/\d{4}$' THEN 'DD/MM/YYYY'
         WHEN instance_date IS NULL OR instance_date = '' THEN 'blank'
         ELSE 'other'
       END AS pattern,
       COUNT(*)
FROM staging.transactions_raw
GROUP BY 1;


-- Query #6 - Checks if transaction_id column is truly unique
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT transaction_id) AS distinct_ids
FROM staging.transactions_raw;


-- Query #7 - Checks if project_number and project_id are truly unique
SELECT COUNT(*) AS project_rows, COUNT(DISTINCT project_number) AS distinct_numbers,
       COUNT(DISTINCT project_id) AS distinct_ids
FROM staging.projects_raw;