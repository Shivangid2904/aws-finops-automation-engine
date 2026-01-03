SELECT 
    DATE(line_item_usage_start_date) AS day,
    SUM(CAST(line_item_unblended_cost AS DOUBLE)) AS cost
FROM finops_cur_db.cur_data
GROUP BY 1
ORDER BY day;
