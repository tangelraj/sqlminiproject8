CREATE TABLE sales_transactions (
  txn_id SERIAL PRIMARY KEY,
  sale_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  store_id INT,
  product_id INT,
  customer_id INT,
  quantity INT,
  total_amount DECIMAL(10,2)
);
-- 1. Load distinct dates into dim_time
INSERT INTO dim_time (date, day, month, month_name, quarter, year)
SELECT DISTINCT 
  DATE(sale_time),
  EXTRACT(DAY FROM sale_time),
  EXTRACT(MONTH FROM sale_time),
  TO_CHAR(sale_time, 'Month'),
  EXTRACT(QUARTER FROM sale_time),
  EXTRACT(YEAR FROM sale_time)
FROM sales_transactions st
WHERE NOT EXISTS (
  SELECT 1 FROM dim_time dt WHERE dt.date = DATE(st.sale_time)
);

-- 2. Load into fact_sales
INSERT INTO fact_sales (time_id, store_id, product_id, customer_id, quantity, total_amount)
SELECT 
  t.time_id,
  st.store_id,
  st.product_id,
  st.customer_id,
  st.quantity,
  st.total_amount
FROM sales_transactions st
JOIN dim_time t ON t.date = DATE(st.sale_time);
SELECT t.date, SUM(fs.total_amount) AS daily_sales
FROM fact_sales fs
JOIN dim_time t ON fs.time_id = t.time_id
GROUP BY t.date
ORDER BY t.date;
SELECT t.year, t.month, t.month_name, SUM(fs.total_amount) AS monthly_sales
FROM fact_sales fs
JOIN dim_time t ON fs.time_id = t.time_id
GROUP BY t.year, t.month, t.month_name
ORDER BY t.year, t.month;
SELECT t.year, t.quarter, SUM(fs.total_amount) AS quarterly_sales
FROM fact_sales fs
JOIN dim_time t ON fs.time_id = t.time_id
GROUP BY t.year, t.quarter
ORDER BY t.year, t.quarter;
