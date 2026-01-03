SELECT
    line_item_resource_id AS instance_id,
    SUM(CAST(line_item_usage_amount AS DOUBLE)) AS total_hours
FROM finops_cur_db.cur_data
WHERE line_item_product_code = 'AmazonEC2'
  AND line_item_usage_type LIKE '%BoxUsage%'
GROUP BY line_item_resource_id
ORDER BY total_hours ASC