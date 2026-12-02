-- Create the ZuuBites database
CREATE DATABASE ZuuBites;

-- Select the database
USE ZuuBites;

-- Verify loaded tables
SELECT * FROM dbo.customers;

SELECT * FROM dbo.orders;

SELECT * FROM dbo.order_items;

SELECT * FROM dbo.kitchens;

SELECT * FROM dbo.menu_items;


-- Q01: Row Count Validation
SELECT
    (SELECT COUNT(*) FROM dbo.kitchens) AS Kitchens,
    (SELECT COUNT(*) FROM dbo.menu_items) AS Menu_Items,
    (SELECT COUNT(*) FROM dbo.customers) AS Customers,
    (SELECT COUNT(*) FROM dbo.orders) AS Orders,
    (SELECT COUNT(*) FROM dbo.order_items) AS Order_Items;

-- Q01: 2025 Checkpoint Validation
-- Orders: (Orders placed, Delivered orders, Cancelled orders and Cancelled orders rate)
SELECT COUNT(*) AS orders_placed,
       SUM(CASE WHEN Status_Clean = 'Delivered' THEN 1 ELSE 0 END) AS delivered,
       SUM(CASE WHEN Status_Clean = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       CAST(100.0 * SUM(CASE WHEN Status_Clean = 'Cancelled' THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS cancel_rate_pct
FROM dbo.orders
WHERE CONVERT(DATE, LEFT(Order_Placed, 8), 5) >= '20250101'
  AND CONVERT(DATE, LEFT(Order_Placed, 8), 5) <  '20260101'

-- Sales: (Customers with delivered orders, Items Sold, Gross item sales, Discounts, Avg net order value)
WITH sales AS (
    -- Step 1: get one row per order line, and do the math once
    SELECT o.Order_ID_Clean   AS order_id,
           c.CustomerID_Clean AS customer_id,
           i.Qty_Clean        AS qty,
           i.Qty_Clean * i.Unit_Price_Clean AS gross,
           i.Qty_Clean * i.Unit_Price_Clean * o.Discount_Clean / 100.0 AS discount
    FROM dbo.orders AS o
    JOIN dbo.order_items AS i
        ON o.Order_ID_Clean = i.[Order ID]
    LEFT JOIN dbo.customers AS c
        ON o.Customer_ID_Clean = c.CustomerID_Clean
    WHERE o.Status_Clean = 'Delivered'
      AND o.[Order Placed] >= '20250101'
      AND o.[Order Placed] <  '20260101'
)
-- Step 2: summarise those rows
SELECT COUNT(DISTINCT customer_id) AS known_customers,
       COUNT(*)                    AS order_lines,
       SUM(qty)                    AS items_sold,
       SUM(gross)                  AS gross_sales,
       CAST(SUM(discount)         AS DECIMAL(18,2)) AS discounts,
       CAST(SUM(gross - discount) AS DECIMAL(18,2)) AS net_sales,
       CAST(SUM(gross - discount) / COUNT(DISTINCT order_id)
            AS DECIMAL(10,2))      AS avg_order_value
FROM sales;



-- Q01: Leftover Records for Management