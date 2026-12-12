USE ZuuBites;

WITH line AS (
    SELECT i.Order_ID,
           CASE WHEN i.Qty_Clean = 0 THEN 1 ELSE i.Qty_Clean END AS qty,
           ISNULL(TRY_CAST(i.Unit_Price_Clean AS DECIMAL(10,2)), 0) AS price,
           ISNULL(TRY_CAST(REPLACE(o.Discount_Clean, '%', '') AS DECIMAL(5,2)), 0) AS discount_pct,
           m.unit_cost            
    FROM dbo.order_items AS i
    JOIN dbo.orders AS o ON i.Order_ID = o.Order_ID_Clean
    LEFT JOIN dbo.menu_items AS m ON i.Item_Code = m.item_code
    WHERE o.Status_Clean = 'Delivered' AND o.Order_Placed >= '20250401' AND o.Order_Placed <  '20251219'
),
order_totals AS (
    SELECT Order_ID,
           SUM(qty * price * (100 - discount_pct) / 100.0) AS net_revenue,
           SUM(CASE WHEN unit_cost IS NOT NULL THEN qty * price * (100 - discount_pct) / 100.0 - qty * unit_cost END) AS gross_profit,
           SUM(CASE WHEN unit_cost IS NOT NULL THEN qty * price * (100 - discount_pct) / 100.0 ELSE 0 END) AS revenue_with_cost,
           SUM(CASE WHEN unit_cost IS NULL THEN qty * price * (100 - discount_pct) / 100.0 ELSE 0 END) AS revenue_no_cost,
           SUM(CASE WHEN unit_cost IS NOT NULL AND price = 0 THEN qty * unit_cost ELSE 0 END) AS free_item_cost
    FROM line
    GROUP BY Order_ID
)
SELECT o.Order_ID_Clean AS order_id,
       CAST(o.Order_Placed AS DATE) AS order_date,
       DATENAME(WEEKDAY, o.Order_Placed) AS weekday_name,
       CASE WHEN DATENAME(WEEKDAY, o.Order_Placed) = 'Tuesday' THEN 'Tuesday' ELSE 'Other days' END  AS day_type,
       CASE WHEN o.Order_Placed <  '20250701' THEN 'Before' WHEN o.Order_Placed <  '20251001' THEN 'During' ELSE 'After' END  AS period,
       t.net_revenue,
       ISNULL(t.gross_profit, 0) AS gross_profit,
       t.revenue_with_cost,
       t.revenue_no_cost,
       t.free_item_cost,
       o.Promo_Code_Clean AS promo_code
FROM dbo.orders AS o
JOIN order_totals AS t ON o.Order_ID_Clean = t.Order_ID
WHERE o.Status_Clean = 'Delivered' AND o.Order_Placed >= '20250401' AND o.Order_Placed <  '20251219'
ORDER BY o.Order_ID_Clean;