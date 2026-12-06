-- Q4: What should stay on the menu?


-- (a) Top 3 items by gross profit in each category
WITH line AS (
    SELECT m.category,
           m.item_code,
           m.item_name,
           m.unit_cost,
           CASE WHEN i.Qty_Clean = 0 THEN 1 ELSE i.Qty_Clean END AS qty,
           ISNULL(TRY_CAST(i.Unit_Price_Clean AS DECIMAL(10,2)), 0) AS unit_price,
           ISNULL(TRY_CAST(REPLACE(o.Discount_Clean, '%', '') AS DECIMAL(5,2)), 0) AS discount_pct
    FROM dbo.order_items AS i
    JOIN dbo.orders      AS o ON i.Order_ID  = o.Order_ID_Clean
    JOIN dbo.menu_items  AS m ON i.Item_Code = m.item_code
    WHERE o.Status_Clean = 'Delivered'
      AND o.Order_Placed >= '20250101'
      AND o.Order_Placed <  '20260101'
),
item AS (
    SELECT category, item_code, item_name,
           SUM(qty) AS units,
           SUM(qty * unit_price * (100 - discount_pct) / 100.0) AS net_revenue,
           SUM(qty * unit_price * (100 - discount_pct) / 100.0 - qty * unit_cost) AS gross_profit
    FROM line
    GROUP BY category, item_code, item_name
),
ranked AS (
    SELECT *,
           SUM(gross_profit) OVER (PARTITION BY category) AS category_gross_profit,
           ROW_NUMBER() OVER (PARTITION BY category
                              ORDER BY gross_profit DESC) AS rank_in_category
    FROM item
)
SELECT category,
       rank_in_category,
       item_code,
       item_name,
       units,
       CAST(net_revenue  AS DECIMAL(14,2)) AS net_revenue,
       CAST(gross_profit AS DECIMAL(14,2)) AS gross_profit,
       CAST(100.0 * gross_profit / NULLIF(net_revenue, 0) AS DECIMAL(5,2)) AS margin_pct,
       CAST(100.0 * gross_profit / category_gross_profit AS DECIMAL(5,2))  AS share_of_category_gp_pct
FROM ranked
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category;

-- (b) Menu items with no sales in 2025
SELECT m.item_code, m.item_name, m.category, m.current_price
FROM dbo.menu_items AS m
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.order_items AS i
    JOIN dbo.orders      AS o ON i.Order_ID = o.Order_ID_Clean
    WHERE i.Item_Code = m.item_code
      AND o.Status_Clean = 'Delivered'
      AND o.Order_Placed >= '20250101'
      AND o.Order_Placed <  '20260101'
)
ORDER BY m.category, m.item_code;
