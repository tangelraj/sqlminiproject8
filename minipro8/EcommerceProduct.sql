CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name TEXT
);

CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    product_id INT REFERENCES products(product_id),
    quantity INT,
    sale_date DATE
);
-- Products
INSERT INTO products (product_name) VALUES 
('Phone'), ('Laptop'), ('Tablet'), ('Headphones'), ('Smartwatch');

-- Sales (assume daily entries)
INSERT INTO sales (product_id, quantity, sale_date) VALUES 
(1, 100, '2025-07-01'),
(2, 80,  '2025-07-01'),
(1, 150, '2025-07-07'),
(2, 200, '2025-07-07'),
(3, 70,  '2025-07-07'),
(1, 130, '2025-07-14'),
(4, 90,  '2025-07-14'),
(5, 50,  '2025-07-14'),
(2, 160, '2025-07-21'),
(3, 90,  '2025-07-21');
WITH weekly_sales AS (
    SELECT
        product_id,
        DATE_TRUNC('week', sale_date)::date AS week_start,
        SUM(quantity) AS total_sales
    FROM sales
    GROUP BY product_id, week_start
),
ranked_sales AS (
    SELECT *,
        RANK() OVER (PARTITION BY week_start ORDER BY total_sales DESC) AS sales_rank,
        DENSE_RANK() OVER (PARTITION BY week_start ORDER BY total_sales DESC) AS dense_sales_rank
    FROM weekly_sales
)
SELECT p.product_name, week_start, total_sales, sales_rank, dense_sales_rank
FROM ranked_sales r
JOIN products p ON p.product_id = r.product_id
ORDER BY week_start, sales_rank;
WITH weekly_sales AS (
    SELECT
        product_id,
        DATE_TRUNC('week', sale_date)::date AS week_start,
        SUM(quantity) AS total_sales
    FROM sales
    GROUP BY product_id, week_start
),
ranked_sales AS (
    SELECT *,
        RANK() OVER (PARTITION BY week_start ORDER BY total_sales DESC) AS sales_rank
    FROM weekly_sales
),
rank_with_lag AS (
    SELECT *,
        LAG(sales_rank) OVER (PARTITION BY product_id ORDER BY week_start) AS prev_rank
    FROM ranked_sales
)
SELECT p.product_name, week_start, total_sales, sales_rank, prev_rank
FROM rank_with_lag r
JOIN products p ON p.product_id = r.product_id
ORDER BY week_start, sales_rank;
WITH product_performance AS (
    SELECT
        product_id,
        DATE_TRUNC('week', sale_date)::date AS week_start,
        SUM(quantity) AS total_sales
    FROM sales
    GROUP BY product_id, week_start
)
SELECT p.product_name, week_start, total_sales
FROM product_performance pp
JOIN products p ON p.product_id = pp.product_id
ORDER BY p.product_name, week_start;
