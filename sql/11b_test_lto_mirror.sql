-- Script 11b tests the lease-to-own hypothesis (D44). Run it after script 11:
SELECT SUM(g1) AS sales_rows, SUM(g2) AS mortgage_rows, SUM(LEAST(g1, g2)) AS paired
FROM (SELECT procedure_id, instance_date, area_id, actual_worth, procedure_area,
             COUNT(*) FILTER (WHERE trans_group_id = 1) AS g1,
             COUNT(*) FILTER (WHERE trans_group_id = 2) AS g2
      FROM clean.transactions
      WHERE procedure_id IN (107,110,361,371,715,814)
      GROUP BY 1, 2, 3, 4, 5) x;