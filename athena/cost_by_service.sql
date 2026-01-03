SELECT product_servicecode AS service,
       SUM(line_item_unblended_cost) AS total_cost
FROM finops_cur_db.cur_data
GROUP BY product_servicecode
ORDER BY total_cost DESC;
