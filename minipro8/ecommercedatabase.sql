DROP TABLE IF EXISTS shipments, payments, order_details, orders, products, customers;

CREATE TABLE customers (
  customer_id SERIAL PRIMARY KEY,
  name VARCHAR(100),
  email VARCHAR(100) UNIQUE,
  country VARCHAR(50),
  registered_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE products (
  product_id SERIAL PRIMARY KEY,
  name VARCHAR(100),
  category VARCHAR(50),
  price NUMERIC(10,2),
  inventory INT
);

CREATE TABLE orders (
  order_id SERIAL PRIMARY KEY,
  customer_id INT REFERENCES customers(customer_id),
  order_date TIMESTAMP DEFAULT NOW(),
  status VARCHAR(20)
);

CREATE TABLE order_details (
  order_detail_id SERIAL PRIMARY KEY,
  order_id INT REFERENCES orders(order_id),
  product_id INT REFERENCES products(product_id),
  quantity INT,
  unit_price NUMERIC(10,2)
);

CREATE TABLE payments (
  payment_id SERIAL PRIMARY KEY,
  order_id INT REFERENCES orders(order_id),
  payment_date TIMESTAMP DEFAULT NOW(),
  amount NUMERIC(10,2),
  method VARCHAR(50)
);

CREATE TABLE shipments (
  shipment_id SERIAL PRIMARY KEY,
  order_id INT REFERENCES orders(order_id),
  shipped_date TIMESTAMP,
  delivered_date TIMESTAMP,
  carrier VARCHAR(50),
  tracking_no VARCHAR(50)
);
-- Customers (20)
INSERT INTO customers (customer_id,name, email, country,registered_at);

-- Products (20)
INSERT INTO products (name, category, price, inventory)
SELECT
  'Product ' || i,
  (ARRAY['Electronics','Home','Toys','Books','Apparel'])[((i-1)%5)+1],
  ROUND(10 + random()*490,2),
  (10 + (i*5)%100)
FROM generate_series(1,20) AS i;

-- Orders (20)
INSERT INTO orders (customer_id, order_date, status)
SELECT
  ((i-1)%20)+1,
  NOW() - ((20-i)*INTERVAL '1 day'),
  (ARRAY['Completed','Pending','Cancelled'])[((i-1)%3)+1]
FROM generate_series(1,20) AS i;

-- Order Details (20)
INSERT INTO order_details (order_id, product_id, quantity, unit_price)
SELECT
  ((i-1)%20)+1,
  ((i*2-1)%20)+1,
  ((i-1)%5)+1,
  p.price
FROM generate_series(1,20) AS i
JOIN products p ON p.product_id = ((i*2-1)%20)+1;

-- Payments (20)
INSERT INTO payments (order_id, payment_date, amount, method)
SELECT
  ((i-1)%20)+1,
  NOW() - ((20-i)*INTERVAL '12 hour'),
  od.quantity * od.unit_price,
  (ARRAY['Credit Card','PayPal','Bank Transfer'])[((i-1)%3)+1]
FROM generate_series(1,20) AS i
JOIN order_details od ON od.order_id = ((i-1)%20)+1;

-- Shipments (20)
INSERT INTO shipments (order_id, shipped_date, delivered_date, carrier, tracking_no)
SELECT
  ((i-1)%20)+1,
  NOW() - ((20-i)*INTERVAL '20 hour'),
  NOW() - ((20-i)*INTERVAL '5 hour'),
  (ARRAY['UPS','FedEx','DHL'])[((i-1)%3)+1],
  'TRACK' || ((i-1)%20+1)::TEXT
FROM generate_series(1,20) AS i;
SELECT
  DATE_TRUNC('month', o.order_date) AS month,
  SUM(od.quantity * od.unit_price) AS total_revenue
FROM orders o
JOIN order_details od ON o.order_id = od.order_id
WHERE o.status = 'Completed'
GROUP BY month
ORDER BY month;
SELECT
  p.name,
  SUM(od.quantity) AS units_sold,
  SUM(od.quantity * od.unit_price) AS revenue
FROM order_details od
JOIN products p ON od.product_id = p.product_id
GROUP BY p.name
ORDER BY revenue DESC
LIMIT 5;
SELECT
  c.customer_id,
  c.name,
  COUNT(DISTINCT o.order_id) AS orders_count,
  SUM(od.quantity * od.unit_price) AS lifetime_spend
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_details od ON o.order_id = od.order_id
WHERE o.status = 'Completed'
GROUP BY c.customer_id, c.name
ORDER BY lifetime_spend DESC;
SELECT
  o.order_id,
  c.name AS customer,
  s.shipped_date,
  s.delivered_date,
  EXTRACT(DAY FROM s.delivered_date - s.shipped_date) AS delivery_days
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN shipments s ON o.order_id = s.order_id
WHERE s.delivered_date IS NOT NULL;
select
  p.product_id,
  p.name,
  p.inventory,
  COALESCE(SUM(od.quantity), 0) AS sold_last_30d
FROM products p
LEFT JOIN order_details od ON p.product_id = od.product_id
JOIN orders o ON od.order_id = o.order_id
WHERE o.order_date > NOW() - INTERVAL '30 days'
GROUP BY p.product_id, p.name, p.inventory
HAVING COALESCE(SUM(od.quantity), 0) > p.inventory * 0.8
ORDER BY sold_last_30d DESC;
