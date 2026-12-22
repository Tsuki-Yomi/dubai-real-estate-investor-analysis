-- Validation checks below, each to be run seperately: 
SELECT COUNT(*) AS areas FROM clean.areas;

SELECT COUNT(*) AS projects,
       COUNT(*) FILTER (WHERE status_pct_conflict) AS status_conflicts,
       COUNT(*) FILTER (WHERE date_order_issue)    AS date_order_issues,
       MIN(start_date) AS first_start, MAX(start_date) AS last_start,
       MIN(completion_date) AS first_completion, MAX(completion_date) AS last_completion
FROM clean.projects;

SELECT COUNT(*) AS finished_with_dates,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY completion_date - end_date) AS median_days_vs_plan,
       COUNT(*) FILTER (WHERE completion_date > end_date) AS completed_after_plan
FROM clean.projects
WHERE project_status = 'FINISHED' AND completion_date IS NOT NULL AND end_date IS NOT NULL;