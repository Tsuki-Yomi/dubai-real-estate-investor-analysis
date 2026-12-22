-- NOTES FOR NEXT SESSION.
-- Ask if each query should be run individually or not.

CREATE SCHEMA IF NOT EXISTS clean;

DROP TABLE IF EXISTS clean.trans_groups;
CREATE TABLE clean.trans_groups AS
SELECT group_id::numeric::int AS group_id, TRIM(name_en) AS group_name
FROM staging.lookup_groups_raw;
ALTER TABLE clean.trans_groups ADD PRIMARY KEY (group_id);

DROP TABLE IF EXISTS clean.procedures;
CREATE TABLE clean.procedures AS
SELECT group_id::numeric::int AS group_id,
       procedure_id::numeric::int AS procedure_id,
       TRIM(name_en) AS procedure_name,
       (NULLIF(TRIM(is_pre_registration),'')::numeric::int = 1) AS is_pre_registration
FROM staging.lookup_procedures_raw;
ALTER TABLE clean.procedures ADD PRIMARY KEY (group_id, procedure_id);

DROP TABLE IF EXISTS clean.areas;
CREATE TABLE clean.areas AS
SELECT CASE WHEN a = 420 THEN 404 ELSE a END AS area_id,
       MAX(INITCAP(REGEXP_REPLACE(TRIM(area_name_en), '\s+', ' ', 'g'))) AS area_name
FROM (SELECT DISTINCT NULLIF(TRIM(area_id),'')::numeric::int AS a, area_name_en
      FROM staging.transactions_raw
      UNION
      SELECT DISTINCT NULLIF(TRIM(area_id),'')::numeric::int, area_name_en
      FROM staging.projects_raw) x
WHERE a IS NOT NULL
GROUP BY 1;
ALTER TABLE clean.areas ADD PRIMARY KEY (area_id);

DROP TABLE IF EXISTS clean.projects;
CREATE TABLE clean.projects AS
SELECT
  project_id::numeric::bigint                              AS project_id,
  project_number::numeric::int                             AS project_number,
  CASE WHEN NULLIF(TRIM(area_id),'')::numeric::int = 420 THEN 404
       ELSE NULLIF(TRIM(area_id),'')::numeric::int END     AS area_id,
  NULLIF(TRIM(master_project_en),'')                       AS master_project,
  NULLIF(TRIM(project_name),'')                            AS project_name,
  NULLIF(TRIM(developer_id),'')::numeric::bigint           AS developer_id,
  NULLIF(TRIM(developer_name),'')                          AS developer_name,
  NULLIF(TRIM(master_developer_id),'')::numeric::bigint    AS master_developer_id,
  NULLIF(TRIM(escrow_agent_id),'')::numeric::bigint        AS escrow_agent_id,
  CASE WHEN TRIM(project_status) = 'FRIEZED' THEN 'FROZEN'
       ELSE NULLIF(TRIM(project_status),'') END            AS project_status,
  NULLIF(TRIM(percent_completed),'')::numeric              AS percent_completed,
  CASE WHEN TRIM(project_start_date) ~ '^\d{4}-\d{2}-\d{2}$'
       THEN TO_DATE(TRIM(project_start_date),'YYYY-MM-DD') END   AS start_date,
  CASE WHEN TRIM(project_end_date) ~ '^\d{4}-\d{2}-\d{2}$'
       THEN TO_DATE(TRIM(project_end_date),'YYYY-MM-DD') END     AS end_date,
  CASE WHEN TRIM(completion_date) ~ '^\d{4}-\d{2}-\d{2}$'
       THEN TO_DATE(TRIM(completion_date),'YYYY-MM-DD') END      AS completion_date,
  CASE WHEN TRIM(cancellation_date) ~ '^\d{4}-\d{2}-\d{2}$'
       THEN TO_DATE(TRIM(cancellation_date),'YYYY-MM-DD') END    AS cancellation_date,
  NULLIF(TRIM(no_of_buildings),'')::numeric::int           AS no_of_buildings,
  NULLIF(TRIM(no_of_lands),'')::numeric::int               AS no_of_lands,
  NULLIF(TRIM(no_of_units),'')::numeric::int               AS no_of_units,
  NULLIF(TRIM(no_of_villas),'')::numeric::int              AS no_of_villas,
  NULLIF(TRIM(project_type_id),'')::numeric::int           AS project_type_id,
  NULLIF(TRIM(project_classification_id),'')::numeric::int AS project_classification_id,
  NULLIF(TRIM(property_id),'')::numeric::bigint            AS property_id,
  NULLIF(TRIM(zoning_authority_en),'')                     AS zoning_authority
FROM staging.projects_raw;

ALTER TABLE clean.projects
  ADD COLUMN status_pct_conflict boolean,
  ADD COLUMN date_order_issue boolean;

UPDATE clean.projects SET
  status_pct_conflict = COALESCE((project_status = 'FINISHED' AND percent_completed < 100)
                              OR (project_status = 'PENDING'  AND percent_completed = 100), FALSE),
  date_order_issue    = COALESCE((end_date < start_date) OR (completion_date < start_date), FALSE);

ALTER TABLE clean.projects ADD PRIMARY KEY (project_id), ADD UNIQUE (project_number);

