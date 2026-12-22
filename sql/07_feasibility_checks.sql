-- Query 1: Does the “nearest metro” vary within an area?
WITH per_area AS (
  SELECT area_id, COUNT(*) AS n,
         COUNT(DISTINCT NULLIF(TRIM(nearest_metro_en),'')) AS metro_values,
         COUNT(*) FILTER (WHERE NULLIF(TRIM(nearest_metro_en),'') IS NULL) AS metro_blank
  FROM staging.transactions_raw GROUP BY 1)
SELECT metro_values, COUNT(*) AS areas, SUM(n) AS rows_
FROM per_area GROUP BY 1 ORDER BY 1;

-- Query 2: Within areas, are blanks mixed with values?
WITH per_area AS (
  SELECT area_id, COUNT(*) AS n,
         COUNT(*) FILTER (WHERE NULLIF(TRIM(nearest_metro_en),'') IS NULL) AS metro_blank
  FROM staging.transactions_raw GROUP BY 1)
SELECT COUNT(*) FILTER (WHERE metro_blank > 0 AND metro_blank < n) AS areas_mixed,
       COUNT(*) AS total_areas
FROM per_area;

-- Query 3: Parking by property type (Sales only):
SELECT property_type_en, reg_type_en, has_parking, COUNT(*)
FROM staging.transactions_raw
WHERE trans_group_id = '1'
GROUP BY 1, 2, 3 ORDER BY 1, 2, 3;

-- Query 4: Projects per area. 
-- Goal: show how many areas have 1 project, 2 projects, and so on.
SELECT projects, COUNT(*) AS areas
FROM (SELECT area_id, COUNT(*) AS projects
      FROM staging.projects_raw
      GROUP BY area_id) AS x
GROUP BY projects
ORDER BY projects;

-- Query 5: Project dates filled, by status:
SELECT project_status, COUNT(*) AS n,
 COUNT(*) FILTER (WHERE NULLIF(project_start_date,'') IS NOT NULL) AS has_start,
 COUNT(*) FILTER (WHERE NULLIF(project_end_date,'') IS NOT NULL) AS has_end,
 COUNT(*) FILTER (WHERE NULLIF(completion_date,'') IS NOT NULL) AS has_completion,
 COUNT(*) FILTER (WHERE NULLIF(cancellation_date,'') IS NOT NULL) AS has_cancellation
FROM staging.projects_raw GROUP BY 1 ORDER BY 2 DESC;