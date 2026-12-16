-- Schema: one table per Excel file
CREATE TABLE customers (
  id      INT PRIMARY KEY,
  name    TEXT NOT NULL,
  address TEXT NOT NULL              -- format: area, zone, city
);
CREATE TABLE delivery_men (
  id           INT PRIMARY KEY,
  name         TEXT NOT NULL,
  working_area TEXT NOT NULL,
  joining_date TIMESTAMP NOT NULL
);
CREATE TABLE orders (
  order_id            INT PRIMARY KEY,
  order_status        TEXT NOT NULL, -- Delivery / Return / Lost
  customer_id         INT NOT NULL REFERENCES customers(id),
  delivery_man_id     INT NOT NULL REFERENCES delivery_men(id),
  pickup_city         TEXT NOT NULL,
  delivery_city       TEXT NOT NULL,
  order_pickup_date   TIMESTAMP NOT NULL,
  order_delivery_date TIMESTAMP NOT NULL
);
CREATE TABLE order_logs (
  id                INT PRIMARY KEY,
  order_id          INT NOT NULL REFERENCES orders(order_id),
  current_status    TEXT NOT NULL,
  description       TEXT NOT NULL,
  city              TEXT NOT NULL,
  log_creation_time TIMESTAMP NOT NULL,
  log_update_time   TIMESTAMP NOT NULL
);
