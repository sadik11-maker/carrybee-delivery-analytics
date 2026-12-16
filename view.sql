-- Reusable view: ageing and SLA flag for every order.
-- Same city = pickup_city equals the final delivery_city.
CREATE VIEW order_sla AS
SELECT
  o.*,
  -- seconds / 36 = hundredths of an hour; rounding there keeps exact halves
  -- (x.xx5) the same as the PostgreSQL result shown in the PDF
  ROUND(EXTRACT(EPOCH FROM (order_delivery_date - order_pickup_date))
        / 36.0) / 100.0 AS aging_hours,
  CASE WHEN pickup_city = delivery_city THEN 24 ELSE 48 END AS sla_hours,
  (order_delivery_date - order_pickup_date)
    > CASE WHEN pickup_city = delivery_city
           THEN INTERVAL '24 hours' ELSE INTERVAL '48 hours' END
    AS sla_breached
FROM orders o;
