-- Q7: Does a bad first order cost us the customer?

-- Select the database
USE ZuuBites;

WITH ranked AS (
    SELECT o.Customer_ID_Clean AS customer_id,
           o.Order_ID_Clean,
           o.Order_Placed,
           o.Delivered_At,
           CAST(o.Promised_Mins AS INT) AS promised,
           ROW_NUMBER() OVER (PARTITION BY o.Customer_ID_Clean
                              ORDER BY o.Order_Placed, o.Order_ID_Clean) AS order_no
    FROM dbo.orders AS o
    JOIN dbo.customers AS c ON o.Customer_ID_Clean = c.CustomerID_Clean
    WHERE o.Status_Clean = 'Delivered'
      AND c.Signup_Date_Clean >= '20240101'
),
first_order AS (
    SELECT customer_id,
           Order_Placed AS first_placed,
           CASE WHEN DATEDIFF(MINUTE, Order_Placed, Delivered_At) > promised THEN 'Late' ELSE 'On time' END AS first_order_result
    FROM ranked
    WHERE order_no = 1
      AND Order_Placed < '20251001'
      AND Delivered_At >= Order_Placed
),
with_repeat AS (
    SELECT f.first_order_result,
           CASE WHEN EXISTS (SELECT 1
                             FROM dbo.orders AS n
                             WHERE n.Customer_ID_Clean = f.customer_id AND n.Status_Clean = 'Delivered'
                                                                       AND n.Order_Placed >  f.first_placed
                                                                       AND n.Order_Placed <  DATEADD(DAY, 60, f.first_placed)) THEN 1 ELSE 0 END AS ordered_again
    FROM first_order AS f
)
SELECT first_order_result,
       COUNT(*)           AS customers,
       SUM(ordered_again) AS ordered_again_within_60_days,
       CAST(100.0 * SUM(ordered_again) / COUNT(*) AS DECIMAL(5,2)) AS repeat_pct
FROM with_repeat
GROUP BY first_order_result
ORDER BY first_order_result DESC;