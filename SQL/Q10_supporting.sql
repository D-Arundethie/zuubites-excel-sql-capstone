-- Q10: Should we push customers to the aggregators?

-- Select the database
USE ZuuBites;

WITH orders AS (
    SELECT i.Order_ID,
           CASE WHEN i.Qty_Clean = 0 THEN 1 ELSE i.Qty_Clean END AS qty,
           -- ISNULL(TRY_CAST(i.Unit_Price_Clean AS FLOAT), 0) AS price,
           CASE WHEN Unit_Price_Clean = 'free_item' THEN 0 ELSE ISNULL(TRY_CAST(Unit_Price_Clean AS FLOAT), 0) END AS price,
           ISNULL(TRY_CAST(REPLACE(o.Discount_Clean, '%', '') AS FLOAT), 0) AS discount_pct,
           TRY_CAST(m.unit_cost AS FLOAT) AS unit_cost
    FROM dbo.order_items AS i
    JOIN dbo.orders AS o ON i.Order_ID = o.Order_ID_Clean
    LEFT JOIN dbo.menu_items AS m ON i.Item_Code = m.item_code
    WHERE o.Status_Clean = 'Delivered' AND o.Order_Placed >= '20250101' AND o.Order_Placed < '20260101'
),
order_totals AS (
    SELECT Order_ID,
           SUM(CAST(qty AS FLOAT)) AS units,
           SUM(qty * price * (100 - discount_pct) / 100.0) AS net_revenue,
           SUM(CASE WHEN unit_cost IS NOT NULL THEN qty * price * (100 - discount_pct) / 100.0 END) AS costed_revenue,
           SUM(CASE WHEN unit_cost IS NOT NULL THEN qty * price * (100 - discount_pct) / 100.0 - qty * unit_cost END) AS gross_profit
    FROM orders
    GROUP BY Order_ID
)
SELECT o.Order_ID_Clean AS order_id,
       o.Channel_Clean AS channel,
       o.Aggregator_Clean AS aggregator,
       o.Promo_Code_Clean AS promo_code,
       o.Customer_ID_Clean AS customer_id,
       o.Delivery_Fee_Clean AS delivery_fee,
       t.units, t.net_revenue, t.costed_revenue,
       ISNULL(t.gross_profit, 0) AS gross_profit
INTO   q10_sup_v3
FROM   dbo.orders AS o
JOIN   order_totals AS t ON o.Order_ID_Clean = t.Order_ID
WHERE  o.Status_Clean = 'Delivered' AND  o.Order_Placed >= '20250101' AND o.Order_Placed < '20260101';

-- Profit per order, not revenue (compared gross profit not sales)
SELECT channel,
       COUNT(*) AS orders,
       CAST(AVG(net_revenue) AS DECIMAL(10,1)) AS net_revenue_per_order,
       CAST(AVG(units * 1.0) AS DECIMAL(5,1)) AS items_per_order,
       CAST(AVG(gross_profit) AS DECIMAL(10,1)) AS gross_profit_per_order,
       CAST(100.0 * SUM(gross_profit) / SUM(costed_revenue) AS DECIMAL(5,1)) AS gross_margin_pct,
       -- CAST(AVG(delivery_fee * 1.0) AS DECIMAL(6,1)) AS avg_delivery_fee
       CAST(AVG(TRY_CAST(delivery_fee AS FLOAT)) AS DECIMAL(10,1)) AS avg_delivery_fee
FROM   q10_sup_v3
GROUP  BY channel
ORDER  BY channel;

-- AGG20 discount
SELECT CASE WHEN promo_code = 'AGG20' THEN 'AGG20 (20% off)' ELSE 'No promo' END AS aggregator_orders,
       COUNT(*) AS orders,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)) AS share_pct,
       CAST(AVG(net_revenue) AS DECIMAL(10,1)) AS net_revenue_per_order,
       CAST(AVG(gross_profit) AS DECIMAL(10,1)) AS gross_profit_per_order
FROM   q10_sup_v3
WHERE  channel = 'Aggregator'
GROUP  BY CASE WHEN promo_code = 'AGG20' THEN 'AGG20 (20% off)' ELSE 'No promo' END;

-- Do we know the customer?
SELECT channel,
       COUNT(*)AS orders,
       SUM(CASE WHEN customer_id = 'N/A' THEN 1 ELSE 0 END) AS orders_without_customer_id,
       CAST(100.0 * SUM(CASE WHEN customer_id = 'N/A' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS pct_without_customer_id
FROM   q10_sup_v3
GROUP  BY channel
ORDER  BY channel;

-- Growing Without Additional Promotion  
SELECT YEAR(o.Order_Placed) AS yr,
       DATEPART(QUARTER, o.Order_Placed) AS qtr,
       COUNT(*) AS delivered_orders,
       SUM(CASE WHEN o.Channel_Clean = 'Aggregator' THEN 1 ELSE 0 END) AS aggregator_orders,
       CAST(100.0 * SUM(CASE WHEN o.Channel_Clean = 'Aggregator' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS aggregator_share_pct
FROM   dbo.orders AS o
WHERE  o.Status_Clean = 'Delivered'
GROUP  BY YEAR(o.Order_Placed), DATEPART(QUARTER, o.Order_Placed)
ORDER  BY yr, qtr;

SELECT YEAR(o.Order_Placed) AS yr,
       CAST(100.0 * SUM(CASE WHEN o.Channel_Clean = 'Aggregator' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS aggregator_share_pct
FROM   dbo.orders AS o
WHERE  o.Status_Clean = 'Delivered'
GROUP  BY YEAR(o.Order_Placed)
ORDER  BY yr;


-- Checks (Troubleshootings)
SELECT Unit_Price_Clean
FROM dbo.order_items
WHERE Unit_Price_Clean IS NOT NULL AND TRY_CAST(Unit_Price_Clean AS DECIMAL(10,2)) IS NULL;

SELECT Discount_Clean
FROM dbo.orders
WHERE Discount_Clean IS NOT NULL AND TRY_CAST(REPLACE(Discount_Clean, '%', '') AS DECIMAL(5,2)) IS NULL;

SELECT unit_cost
FROM dbo.menu_items
WHERE unit_cost IS NOT NULL AND TRY_CAST(unit_cost AS DECIMAL(10,2)) IS NULL;

SELECT Delivery_Fee_Clean
FROM dbo.orders
WHERE Delivery_Fee_Clean IS NOT NULL AND TRY_CAST(Delivery_Fee_Clean AS DECIMAL(10,2)) IS NULL;

SELECT DISTINCT delivery_fee
FROM q10_sup_v3
ORDER BY delivery_fee;