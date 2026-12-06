-- Q6: Are we growing?  Delivered net revenue by month, Jan 2024 - Dec 2025

-- Select the database
USE ZuuBites;

WITH order_value AS (
    SELECT Order_ID,
           SUM(CASE WHEN Qty_Clean = 0 THEN 1 ELSE Qty_Clean END * ISNULL(TRY_CAST(Unit_Price_Clean AS DECIMAL(10,2)), 0)) AS gross_value
    FROM dbo.order_items
    GROUP BY Order_ID
),
monthly AS (
    SELECT DATEFROMPARTS(YEAR(o.Order_Placed), MONTH(o.Order_Placed), 1) AS month_start,
           SUM(v.gross_value
               * (100 - ISNULL(TRY_CAST(REPLACE(o.Discount_Clean, '%', '') AS DECIMAL(5,2)), 0))
               / 100.0) AS net_revenue
    FROM dbo.orders AS o
    JOIN order_value AS v ON o.Order_ID_Clean = v.Order_ID
    WHERE o.Status_Clean = 'Delivered'
      AND o.Order_Placed >= '20240101'
      AND o.Order_Placed <  '20260101'
    GROUP BY DATEFROMPARTS(YEAR(o.Order_Placed), MONTH(o.Order_Placed), 1)
),
calc AS (
    SELECT month_start,
           net_revenue,
           -- December 2025 stops at 18 Dec (last day of data)
           CASE WHEN month_start = '20251201' THEN 18
                ELSE DAY(EOMONTH(month_start)) END AS days_covered,
           LAG(net_revenue, 1)  OVER (ORDER BY month_start) AS prev_month,
           LAG(net_revenue, 12) OVER (ORDER BY month_start) AS same_month_last_year,
           AVG(net_revenue) OVER (ORDER BY month_start
                                  ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS avg_3m,
           ROW_NUMBER() OVER (ORDER BY month_start) AS month_no
    FROM monthly
)
SELECT FORMAT(month_start, 'yyyy-MM') AS month,
       CAST(net_revenue AS DECIMAL(14,2)) AS net_revenue,
       CAST(100.0 * (net_revenue - prev_month) / prev_month AS DECIMAL(6,1)) AS mom_pct,
       CAST(100.0 * (net_revenue - same_month_last_year) / same_month_last_year
            AS DECIMAL(6,1)) AS yoy_pct,
       CASE WHEN month_no >= 3 THEN CAST(avg_3m AS DECIMAL(14,2)) END AS moving_avg_3m,
       days_covered,
       CAST(net_revenue / days_covered AS DECIMAL(12,2)) AS revenue_per_day
FROM calc
ORDER BY month_start;