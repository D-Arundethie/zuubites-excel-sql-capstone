-- Q2: Which kitchen is really performing? 

-- Select the database
USE ZuuBites;

WITH order_value AS (
    -- value of each order before discount (one row per order)
    SELECT Order_ID,
           SUM(CASE WHEN Qty_Clean = 0 THEN 1 ELSE Qty_Clean END
               * ISNULL(TRY_CAST(Unit_Price_Clean AS DECIMAL(10,2)), 0)) AS gross_value
    FROM dbo.order_items
    GROUP BY Order_ID
),
kitchen_2025 AS (
    SELECT o.Kitchen_Clean AS kitchen,
           COUNT(*) AS orders_placed,
           SUM(CASE WHEN o.Status_Clean = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
           SUM(CASE WHEN o.Status_Clean = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
           -- SUM(CASE WHEN o.Status_Clean = 'Delivered' THEN v.gross_value * (100 - o.Discount_Clean) / 100.0 ELSE 0 END) AS net_revenue
           SUM(CASE WHEN o.Status_Clean = 'Delivered' THEN v.gross_value * (100 - CAST(REPLACE(o.Discount_Clean, '%', '') AS DECIMAL(5,2))) / 100.0
                    ELSE 0 END) AS net_revenue


    FROM dbo.orders AS o
    LEFT JOIN order_value AS v ON o.Order_ID_Clean = v.Order_ID
    WHERE o.Order_Placed >= '20250101'
      AND o.Order_Placed <  '20260101'
    GROUP BY o.Kitchen_Clean
),
kitchen_days AS (
    SELECT k.kitchen_name,
           CAST(k.opened_date AS DATE) AS opened_date,
           DATEDIFF(DAY,
                    CASE WHEN CAST(k.opened_date AS DATE) > '20250101'
                         THEN CAST(k.opened_date AS DATE)
                         ELSE CAST('20250101' AS DATE) END, '20251218') + 1 AS trading_days
    FROM dbo.kitchens AS k
)
SELECT RANK() OVER (ORDER BY a.net_revenue / d.trading_days DESC) AS rank_per_day,
       a.kitchen,
       d.opened_date,
       a.orders_placed,
       a.delivered_orders,
       CAST(100.0 * a.delivered_orders / a.orders_placed AS DECIMAL(5,2)) AS delivered_pct,
       CAST(100.0 * a.cancelled_orders / a.orders_placed AS DECIMAL(5,2)) AS cancelled_pct,
       CAST(a.net_revenue AS DECIMAL(14,2))                               AS net_revenue,
       CAST(a.net_revenue / a.delivered_orders AS DECIMAL(10,2))          AS aov,
       d.trading_days,
       CAST(a.net_revenue / d.trading_days AS DECIMAL(12,2))              AS net_revenue_per_trading_day
FROM kitchen_2025 AS a
JOIN kitchen_days AS d ON a.kitchen = d.kitchen_name
ORDER BY rank_per_day;