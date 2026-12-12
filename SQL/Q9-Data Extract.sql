USE ZuuBites;

WITH line AS (
    SELECT i.Order_ID,
           CASE WHEN i.Qty_Clean = 0 THEN 1 ELSE i.Qty_Clean END AS qty,
           ISNULL(TRY_CAST(i.Unit_Price_Clean AS DECIMAL(10,2)), 0) AS price
    FROM dbo.order_items AS i
),
order_totals AS (
    SELECT l.Order_ID,
           SUM(l.qty * l.price) AS gross_value
    FROM line AS l
    GROUP BY l.Order_ID
)
SELECT o.Order_ID_Clean AS order_id,
       CAST(o.Order_Placed AS DATE) AS order_date,
       DATENAME(MONTH, o.Order_Placed) AS [month],
       DATENAME(WEEKDAY, o.Order_Placed) AS [weekday],
       DATEPART(HOUR, o.Order_Placed) AS [hour],
       o.Kitchen_Clean AS kitchen,
       o.Channel_Clean AS channel,
       CAST(t.gross_value * (100 - ISNULL(TRY_CAST(REPLACE(o.Discount_Clean, '%', '') AS DECIMAL(5,2)), 0)) / 100.0 AS DECIMAL(12,2)) AS net_revenue,
       CASE WHEN o.Delivered_At < o.Order_Placed THEN NULL
            WHEN DATEDIFF(MINUTE, o.Order_Placed, o.Delivered_At) <= o.Promised_Mins THEN 1 ELSE 0 END AS on_time

FROM dbo.orders AS o
JOIN order_totals AS t ON o.Order_ID_Clean = t.Order_ID
WHERE o.Status_Clean = 'Delivered'
  AND o.Order_Placed >= '20250101' AND o.Order_Placed < '20260101'
ORDER BY o.Order_ID_Clean;