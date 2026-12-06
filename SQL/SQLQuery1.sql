
-- C2. Sales. Expected: 3202 | 41084 | 61130 | 61844250 | 2173374 | 59670876 | 3259.81
SELECT COUNT(DISTINCT c.CustomerID_Clean) AS known_customers,
       COUNT(*)         AS order_lines,
       SUM(i.Qty_Clean) AS items_sold,
       SUM(i.Qty_Clean * i.Unit_Price_Clean) AS gross_sales,
       CAST(SUM(i.Qty_Clean * i.Unit_Price_Clean * o.Discount_Clean / 100.0)
            AS DECIMAL(18,2)) AS discounts,
       CAST(SUM(i.Qty_Clean * i.Unit_Price_Clean * (100 - o.Discount_Clean) / 100.0)
            AS DECIMAL(18,2)) AS net_sales,
       CAST(SUM(i.Qty_Clean * i.Unit_Price_Clean * (100 - o.Discount_Clean) / 100.0)
            / COUNT(DISTINCT o.Order_ID_Clean)
            AS DECIMAL(10,2)) AS avg_order_value
FROM dbo.orders AS o
JOIN dbo.order_items AS i ON o.Order_ID_Clean = i.[Order ID]
LEFT JOIN dbo.customers AS c ON o.Customer_ID_Clean = c.CustomerID_Clean
WHERE o.Status_Clean = 'Delivered'
  AND o.[Order Placed] >= '20250101' AND o.[Order Placed] < '20260101';

-- C3. Delivery fees (from orders only, so fees are not counted once per line)
-- Expected: 3298450
SELECT SUM(Delivery_Fee_Clean) AS delivery_fees
FROM dbo.orders
WHERE Status_Clean = 'Delivered'
  AND [Order Placed] >= '20250101' AND [Order Placed] < '20260101';

-- C4. On-time delivery. Expected: 69.15
SELECT CAST(AVG(CASE WHEN DATEDIFF(MINUTE, [Order Placed], [Delivered At])
                          <= [Promised Mins]
                     THEN 100.0 ELSE 0 END) AS DECIMAL(5,2)) AS on_time_pct
FROM dbo.orders
WHERE Status_Clean = 'Delivered'
  AND [Delivered At] >= [Order Placed]      -- leave out impossible times
  AND [Order Placed] >= '20250101' AND [Order Placed] < '20260101';

-- C5. Sales of items missing from the menu. Expected: 429620
SELECT SUM(i.Qty_Clean * i.Unit_Price_Clean) AS off_menu_sales
FROM dbo.orders AS o
JOIN dbo.order_items AS i ON o.Order_ID_Clean = i.[Order ID]
LEFT JOIN dbo.menu_items AS m ON i.[Item Code] = m.item_code
WHERE m.item_code IS NULL
  AND o.Status_Clean = 'Delivered'
  AND o.[Order Placed] >= '20250101' AND o.[Order Placed] < '20260101';

-- C6. Is 2025 complete? Expected last order: 2025-12-18
SELECT MIN([Order Placed]) AS first_order,
       MAX([Order Placed]) AS last_order
FROM dbo.orders
WHERE [Order Placed] >= '20250101' AND [Order Placed] < '20260101';

/* ========== D. Left over: what a manager should know (all years) ========== */
SELECT 'Orders with no customer ID' AS issue, COUNT(*) AS rows_affected
FROM dbo.orders
WHERE Customer_ID_Clean IS NULL
UNION ALL
SELECT 'Orders with a customer ID not in customers', COUNT(*)
FROM dbo.orders AS o
LEFT JOIN dbo.customers AS c ON o.Customer_ID_Clean = c.CustomerID_Clean
WHERE o.Customer_ID_Clean IS NOT NULL AND c.CustomerID_Clean IS NULL
UNION ALL
SELECT 'Order lines for items not on the menu', COUNT(*)
FROM dbo.order_items AS i
LEFT JOIN dbo.menu_items AS m ON i.[Item Code] = m.item_code
WHERE m.item_code IS NULL
UNION ALL
SELECT 'Order lines with quantity 0', COUNT(*)
FROM dbo.order_items
WHERE Qty_Clean = 0
UNION ALL
SELECT 'Delivered orders with zero item sales', COUNT(*)
FROM (SELECT o.Order_ID_Clean
      FROM dbo.orders AS o
      JOIN dbo.order_items AS i ON o.Order_ID_Clean = i.[Order ID]
      WHERE o.Status_Clean = 'Delivered'
      GROUP BY o.Order_ID_Clean
      HAVING SUM(i.Qty_Clean * i.Unit_Price_Clean) = 0) AS z
UNION ALL
SELECT 'Delivery time earlier than order time', COUNT(*)
FROM dbo.orders
WHERE [Delivered At] < [Order Placed]
UNION ALL
SELECT 'Orders dated before the customer signed up', COUNT(*)
FROM dbo.orders AS o
JOIN dbo.customers AS c ON o.Customer_ID_Clean = c.CustomerID_Clean
WHERE CAST(o.[Order Placed] AS DATE) < c.Signup_Date_Clean
UNION ALL
SELECT 'Free item lines', COUNT(*)
FROM dbo.order_items
WHERE Is_Free_Item = 1
UNION ALL
SELECT 'Payments recorded as COD, separate from Cash', COUNT(*)
FROM dbo.orders
WHERE Payment_Method_Clean = 'COD'
UNION ALL
SELECT 'Customers with an invalid mobile number', COUNT(*)
FROM dbo.customers
WHERE Mobile_Clean = 'Invalid-Short'
UNION ALL
SELECT 'Customers with no email', COUNT(*)
FROM dbo.customers
WHERE Email_Clean IS NULL
UNION ALL
SELECT 'Customers with no city', COUNT(*)
FROM dbo.customers
WHERE City_Clean IS NULL
UNION ALL
SELECT 'City spelled Kurunagala (kitchen is Kurunegala)', COUNT(*)
FROM dbo.customers
WHERE City_Clean = 'Kurunagala'
UNION ALL
SELECT 'City is Mt Lavinia or Dehiwala-Mt Lavinia', COUNT(*)
FROM dbo.customers
WHERE City_Clean IN ('Mt Lavinia', 'Dehiwala-Mt Lavinia');
GO