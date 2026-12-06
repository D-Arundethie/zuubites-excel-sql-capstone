-- Q5: Win-back SMS list

-- Select the database
USE ZuuBites;

-- 1. How many customers, and how many we cannot text
WITH winback AS (
    SELECT o.Customer_ID_Clean AS customer_id,
           COUNT(*) AS delivered_orders
    FROM dbo.orders AS o
    WHERE o.Customer_ID_Clean <> 'N/A'
      AND o.Status_Clean = 'Delivered'
      AND o.Order_Placed >= '20250101'
      AND o.Order_Placed <  '20250701'
    GROUP BY o.Customer_ID_Clean
    HAVING COUNT(*) >= 3
       AND NOT EXISTS (SELECT 1
                       FROM dbo.orders AS later
                       WHERE later.Customer_ID_Clean = o.Customer_ID_Clean AND later.Order_Placed >= '20250701')
)
SELECT COUNT(*) AS winback_customers,
       SUM(CASE WHEN c.CustomerID_Clean IS NULL
                  OR c.Mobile_Clean = 'Invalid-Short' THEN 1 ELSE 0 END) AS cannot_text,
       SUM(CASE WHEN c.CustomerID_Clean IS NOT NULL
                 AND c.Mobile_Clean <> 'Invalid-Short' THEN 1 ELSE 0 END) AS can_text
FROM winback AS w
LEFT JOIN dbo.customers AS c ON w.customer_id = c.CustomerID_Clean;

-- 2. The list for the outside SMS company
WITH winback AS (
    SELECT o.Customer_ID_Clean AS customer_id,
           COUNT(*) AS delivered_orders
    FROM dbo.orders AS o
    WHERE o.Customer_ID_Clean <> 'N/A'
      AND o.Status_Clean = 'Delivered'
      AND o.Order_Placed >= '20250101'
      AND o.Order_Placed <  '20250701'
    GROUP BY o.Customer_ID_Clean
    HAVING COUNT(*) >= 3
       AND NOT EXISTS (SELECT 1
                       FROM dbo.orders AS later
                       WHERE later.Customer_ID_Clean = o.Customer_ID_Clean
                         AND later.Order_Placed >= '20250701')
)
SELECT '94' + SUBSTRING(c.Mobile_Clean, 2, 9) AS mobile_number,
       c.FirstName_Clean                      AS first_name
FROM winback AS w
JOIN dbo.customers AS c ON w.customer_id = c.CustomerID_Clean
WHERE c.Mobile_Clean <> 'Invalid-Short'
ORDER BY w.delivered_orders DESC, w.customer_id;