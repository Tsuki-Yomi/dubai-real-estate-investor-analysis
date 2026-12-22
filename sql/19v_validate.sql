SELECT sales_segment, COUNT(*) AS area_years, COUNT(*) FILTER (WHERE meets_min_sales) AS with_30_plus_sales
FROM analytics.area_year_price GROUP BY 1 ORDER BY 1;