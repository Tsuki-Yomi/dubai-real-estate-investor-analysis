-- Read-only login for Power BI. Run once as an administrator.
-- Replace the placeholder with a strong password of your own. Never commit a real password.
CREATE ROLE powerbi_reader LOGIN PASSWORD '<choose-a-strong-password>';
GRANT CONNECT ON DATABASE dubai_real_estate_project TO powerbi_reader;
GRANT USAGE ON SCHEMA analytics TO powerbi_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO powerbi_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA analytics GRANT SELECT ON TABLES TO powerbi_reader;
