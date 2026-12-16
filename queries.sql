-- Q1a. Overall delivery success rate = delivered orders / all closed orders
SELECT
  COUNT(*)                                              AS total_orders,
  COUNT(*) FILTER (WHERE order_status = 'Delivery')     AS delivered,
  COUNT(*) FILTER (WHERE order_status = 'Return')       AS returned,
  COUNT(*) FILTER (WHERE order_status = 'Lost')         AS lost,
  ROUND(100.0 * COUNT(*) FILTER (WHERE order_status = 'Delivery')
        / COUNT(*), 2)                                  AS success_rate_pct
FROM orders;

-- Q1b. Daily average return ratio
-- Step 1: return ratio of each day (day = date the order closed).
-- Step 2: simple average of those daily ratios.
WITH daily AS (
  SELECT
    order_delivery_date::date AS closing_day,
    COUNT(*)                  AS orders_closed,
    COUNT(*) FILTER (WHERE order_status = 'Return') AS returned
  FROM orders
  GROUP BY order_delivery_date::date
)
SELECT
  COUNT(*)                                        AS days,
  ROUND(AVG(100.0 * returned / orders_closed), 2) AS daily_avg_return_ratio_pct,
  ROUND(100.0 * SUM(returned) / SUM(orders_closed), 2)
                                                  AS overall_return_ratio_pct
FROM daily;

-- Q1c. Orders that breached SLA (same city > 24 h, outside city > 48 h)
SELECT
  CASE GROUPING(sla_hours)
    WHEN 1 THEN 'All orders'
    ELSE CASE sla_hours WHEN 24 THEN 'Same city (24 h)'
                        ELSE 'Outside city (48 h)' END
  END                                         AS delivery_type,
  COUNT(*)                                    AS total_orders,
  COUNT(*) FILTER (WHERE sla_breached)        AS breached,
  ROUND(100.0 * COUNT(*) FILTER (WHERE sla_breached)
        / COUNT(*), 2)                        AS breach_rate_pct
FROM order_sla
GROUP BY ROLLUP (sla_hours)
ORDER BY GROUPING(sla_hours), sla_hours;

-- Q2. Customers who received more than one order in the last 7 days
-- "Received" means order_status 'Delivery' (returned/lost never reached them).
-- "Last 7 days" means 7 x 24 h back from the latest order_delivery_date.
WITH ref AS (
  SELECT MAX(order_delivery_date) AS max_ts FROM orders
),
repeat_customers AS (
  SELECT o.customer_id, COUNT(*) AS orders_received
  FROM orders o CROSS JOIN ref
  WHERE o.order_status = 'Delivery'
    AND o.order_delivery_date >= ref.max_ts - INTERVAL '7 days'
  GROUP BY o.customer_id
  HAVING COUNT(*) > 1
)
SELECT COUNT(*) AS customers_with_multiple_deliveries
FROM repeat_customers;

-- Q2 supporting table: the customers behind the count
SELECT c.id AS customer_id, c.name AS customer_name,
       COUNT(*) AS orders_received
FROM orders o
JOIN customers c ON c.id = o.customer_id
WHERE o.order_status = 'Delivery'
  AND o.order_delivery_date >=
      (SELECT MAX(order_delivery_date) FROM orders) - INTERVAL '7 days'
GROUP BY c.id, c.name
HAVING COUNT(*) > 1
ORDER BY orders_received DESC, customer_id;

-- Q3. Distinct customers who received an order outside their registered city
-- Registered city = third part of the address "area, zone, city".
-- TRIM removes the space that follows the comma.
SELECT COUNT(DISTINCT o.customer_id) AS customers_with_city_mismatch
FROM orders o
JOIN customers c ON c.id = o.customer_id
WHERE o.order_status = 'Delivery'
  AND o.delivery_city <> TRIM(SPLIT_PART(c.address, ',', 3));

-- Q4. Top 3 delivery men per delivery_city by delivered order count
-- Ties on delivered count are broken by higher success rate, then lower id,
-- so each city returns exactly three rows.
WITH perf AS (
  SELECT
    o.delivery_city, d.id AS delivery_man_id, d.name AS delivery_man_name,
    COUNT(*) FILTER (WHERE o.order_status = 'Delivery') AS delivered_orders,
    COUNT(*)                                            AS total_orders,
    ROUND(100.0 * COUNT(*) FILTER (WHERE o.order_status = 'Delivery')
          / COUNT(*), 1)                                AS success_rate_pct
  FROM orders o
  JOIN delivery_men d ON d.id = o.delivery_man_id
  GROUP BY o.delivery_city, d.id, d.name
),
ranked AS (
  SELECT perf.*,
         ROW_NUMBER() OVER (
           PARTITION BY delivery_city
           ORDER BY delivered_orders DESC, success_rate_pct DESC,
                    delivery_man_id) AS city_rank
  FROM perf
)
SELECT delivery_city, city_rank, delivery_man_id, delivery_man_name,
       delivered_orders, total_orders, success_rate_pct
FROM ranked
WHERE city_rank <= 3
ORDER BY delivery_city, city_rank;

-- Q5. Delivery men with tenure > 30 days and return ratio > 20%
-- Tenure is measured to the latest order_delivery_date in the dataset.
-- Return ratio = returned orders / all orders handled by the delivery man.
WITH ref AS (
  SELECT MAX(order_delivery_date)::date AS max_day FROM orders
)
SELECT
  d.id                              AS delivery_man_id,
  d.name                            AS delivery_man_name,
  d.working_area,
  ref.max_day - d.joining_date::date AS tenure_days,
  COUNT(*)                          AS total_orders,
  COUNT(*) FILTER (WHERE o.order_status = 'Return') AS returned_orders,
  ROUND(100.0 * COUNT(*) FILTER (WHERE o.order_status = 'Return')
        / COUNT(*), 2)              AS return_ratio
FROM delivery_men d
JOIN orders o ON o.delivery_man_id = d.id
CROSS JOIN ref
GROUP BY d.id, d.name, d.working_area, d.joining_date, ref.max_day
HAVING ref.max_day - d.joining_date::date > 30
   AND 1.0 * COUNT(*) FILTER (WHERE o.order_status = 'Return')
       / COUNT(*) > 0.20
ORDER BY return_ratio DESC, delivery_man_id;

-- Q6. Orders with a City Change, taken from the order_logs description text:
-- "On hold - City Change processed. Delivery City: A -> B. Reason: <reason>"
SELECT
  l.order_id,
  TRIM(SPLIT_PART(l.description, 'Reason:', 2)) AS city_change_reason,
  s.order_status                                AS final_status,
  s.aging_hours,
  CASE WHEN s.sla_breached THEN 'Yes' ELSE 'No' END AS sla_breached
FROM order_logs l
JOIN order_sla s ON s.order_id = l.order_id
WHERE l.description ILIKE '%City Change%'
ORDER BY l.order_id;

-- Q6 summary: how many City Change orders were ultimately returned?
WITH cc AS (
  SELECT DISTINCT order_id
  FROM order_logs
  WHERE description ILIKE '%City Change%'
)
SELECT
  COUNT(*)                                           AS city_change_orders,
  COUNT(*) FILTER (WHERE s.order_status = 'Return')  AS returned,
  COUNT(*) FILTER (WHERE s.order_status = 'Delivery') AS delivered,
  COUNT(*) FILTER (WHERE s.order_status = 'Lost')    AS lost,
  COUNT(*) FILTER (WHERE s.sla_breached)             AS sla_breached,
  ROUND(100.0 * COUNT(*) FILTER (WHERE s.order_status = 'Return')
        / COUNT(*), 2)                               AS return_rate_pct
FROM cc
JOIN order_sla s USING (order_id);

