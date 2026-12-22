DROP VIEW IF EXISTS analytics.dim_area;
CREATE VIEW analytics.dim_area AS
SELECT a.area_id, a.area_name, COALESCE(m.community_name, a.area_name) AS community_name
FROM clean.areas a
LEFT JOIN (VALUES
  ('Marsa Dubai', 'Dubai Marina'),
  ('Burj Khalifa', 'Downtown Dubai'),
  ('Al Barsha South Fourth', 'Jumeirah Village Circle'),
  ('Hadaeq Sheikh Mohammed Bin Rashid', 'Dubai Hills Estate'),
  ('Madinat Al Mataar', 'Dubai South'),
  ('Al Thanyah Fifth', 'Jumeirah Lakes Towers'),
  ('Dubai Investment Park First', 'Dubai Investment Park'),
  ('Dubai Investment Park Second', 'Dubai Investment Park'),
  ('Al Hebiah First', 'Motor City'),
  ('Al Hebiah Fourth', 'Dubai Sports City'),
  ('Al Hebiah Fifth', 'Golf City')
) AS m(area_name, community_name) ON m.area_name = a.area_name;