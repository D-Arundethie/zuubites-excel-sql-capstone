-- Q3: Are we keeping our delivery promise?

-- Select the database
USE ZuuBites;

-- Kitchen x Quarter
WITH delivered AS (
    SELECT Kitchen_Clean AS kitchen,
           DATEPART(QUARTER, Order_Placed) AS qtr,
           CASE WHEN Delivered_At >= Order_Placed THEN 1 ELSE 0 END AS has_valid_time,
           CASE WHEN Delivered_At >= Order_Placed AND DATEDIFF(MINUTE, Order_Placed, Delivered_At) <= CAST(Promised_Mins AS INT) THEN 1 ELSE 0 END AS is_on_time
    FROM dbo.orders
    WHERE Status_Clean = 'Delivered'
      AND Order_Placed >= '20250101'
      AND Order_Placed <  '20260101'
),
quarterly AS (
    SELECT kitchen,
           qtr,
           COUNT(*)            AS delivered_orders,
           SUM(has_valid_time) AS timed_orders,
           SUM(is_on_time)     AS on_time_orders,
           CAST(100.0 * SUM(is_on_time) / NULLIF(SUM(has_valid_time), 0)
                AS DECIMAL(5,2)) AS on_time_pct
    FROM delivered
    GROUP BY kitchen, qtr
)
SELECT kitchen,
       'Q' + CAST(qtr AS VARCHAR(1)) AS quarter,
       delivered_orders,
       on_time_pct,
       on_time_pct - LAG(on_time_pct) OVER (PARTITION BY kitchen ORDER BY qtr)
           AS change_pp
FROM quarterly
ORDER BY kitchen, qtr;


-- Which kitchen to visit first?
SELECT kitchen,
       COUNT(*) AS delivered_orders,
       CAST(100.0 * SUM(CASE WHEN Delivered_At >= Order_Placed 
       AND 
       DATEDIFF(MINUTE, Order_Placed, Delivered_At) <= CAST(Promised_Mins AS INT) THEN 1 ELSE 0 END) 
       / 
       NULLIF(SUM(CASE WHEN Delivered_At >= Order_Placed THEN 1 ELSE 0 END), 0) AS DECIMAL(5,2)) 
       AS on_time_pct_2025

FROM (SELECT Kitchen_Clean AS kitchen, Order_Placed, Delivered_At, Promised_Mins
      FROM dbo.orders
      WHERE Status_Clean = 'Delivered'
        AND Order_Placed >= '20250101'
        AND Order_Placed <  '20260101') AS d
GROUP BY kitchen
ORDER BY on_time_pct_2025;


-- Q3 - Summerized way

WITH delivered AS (
    SELECT Kitchen_Clean AS kitchen,
           DATEPART(QUARTER, Order_Placed) AS qtr,
           CASE WHEN Delivered_At >= Order_Placed THEN 1 ELSE 0 END AS has_valid_time,
           CASE WHEN Delivered_At >= Order_Placed
                 AND DATEDIFF(MINUTE, Order_Placed, Delivered_At)
                     <= CAST(Promised_Mins AS INT)
                THEN 1 ELSE 0 END AS is_on_time
    FROM dbo.orders
    WHERE Status_Clean = 'Delivered'
      AND Order_Placed >= '20250101'
      AND Order_Placed <  '20260101'
),
quarterly AS (
    SELECT kitchen, qtr,
           COUNT(*) AS delivered_orders,
           CAST(100.0 * SUM(is_on_time) / NULLIF(SUM(has_valid_time), 0)
                AS DECIMAL(5,2)) AS on_time_pct
    FROM delivered
    GROUP BY kitchen, qtr
),
wide AS (
    SELECT kitchen,
           SUM(CASE WHEN qtr = 1 THEN delivered_orders END) AS orders_Q1,
           SUM(CASE WHEN qtr = 2 THEN delivered_orders END) AS orders_Q2,
           SUM(CASE WHEN qtr = 3 THEN delivered_orders END) AS orders_Q3,
           SUM(CASE WHEN qtr = 4 THEN delivered_orders END) AS orders_Q4,
           MAX(CASE WHEN qtr = 1 THEN on_time_pct END) AS ontime_Q1,
           MAX(CASE WHEN qtr = 2 THEN on_time_pct END) AS ontime_Q2,
           MAX(CASE WHEN qtr = 3 THEN on_time_pct END) AS ontime_Q3,
           MAX(CASE WHEN qtr = 4 THEN on_time_pct END) AS ontime_Q4
    FROM quarterly
    GROUP BY kitchen
)
SELECT kitchen,
       orders_Q1, ontime_Q1,
       orders_Q2, ontime_Q2, ontime_Q2 - ontime_Q1 AS chg_Q2,
       orders_Q3, ontime_Q3, ontime_Q3 - ontime_Q2 AS chg_Q3,
       orders_Q4, ontime_Q4, ontime_Q4 - ontime_Q3 AS chg_Q4
FROM wide
ORDER BY kitchen;