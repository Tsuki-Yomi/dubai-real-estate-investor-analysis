SELECT 'groups' AS t, COUNT(*) FROM staging.lookup_groups_raw
UNION ALL SELECT 'procedures', COUNT(*) FROM staging.lookup_procedures_raw
UNION ALL SELECT 'projects', COUNT(*) FROM staging.projects_raw
UNION ALL SELECT 'transactions', COUNT(*) FROM staging.transactions_raw;