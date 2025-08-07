-- Customers Table
CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    location VARCHAR(100)
);

-- Products Table
CREATE TABLE oltp_products (
    product_id INT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(50),
    price DECIMAL(10,2)
);

-- Orders Table
CREATE TABLE oltp_orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    FOREIGN KEY (customer_id) REFERENCES oltp_customers(customer_id)
);

-- Order Items Table
CREATE TABLE oltp_order_items (
    order_item_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    FOREIGN KEY (order_id) REFERENCES oltp_orders(order_id),
    FOREIGN KEY (product_id) REFERENCES oltp_products(product_id)
);
-- Dimension: Date
CREATE TABLE dim_date (
    date_id DATE PRIMARY KEY,
    day INT,
    month INT,
    quarter INT,
    year INT
);

-- Dimension: Customer
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    location VARCHAR(100)
);

-- Dimension: Product
CREATE TABLE dim_product (
    product_id INT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(50)
);

-- Fact Table: Orders
CREATE TABLE fact_orders (
    order_id INT,
    order_item_id INT,
    date_id DATE,
    customer_id INT,
    product_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    total_amount DECIMAL(12,2),
    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (date_id) REFERENCES dim_date(date_id),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
-- Load Date Dimension
INSERT INTO dim_date (date_id, day, month, quarter, year)
SELECT DISTINCT
    order_date,
    EXTRACT(DAY FROM order_date),
    EXTRACT(MONTH FROM order_date),
    EXTRACT(QUARTER FROM order_date),
    EXTRACT(YEAR FROM order_date)
FROM oltp_orders;

-- Load Customer Dimension
INSERT INTO dim_customer
SELECT DISTINCT customer_id, name, email, location
FROM oltp_customers;

-- Load Product Dimension
INSERT INTO dim_product
SELECT DISTINCT product_id, name, category
FROM oltp_products;
INSERT INTO fact_orders (
    order_id, order_item_id, date_id,
    customer_id, product_id, quantity, unit_price, total_amount
)
SELECT
    o.order_id,
    oi.order_item_id,
    o.order_date AS date_id,
    o.customer_id,
    oi.product_id,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price) AS total_amount
FROM oltp_orders o
JOIN oltp_order_items oi ON o.order_id = oi.order_id;
SELECT
    p.name AS product_name,
    SUM(f.quantity) AS total_sold
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.name
ORDER BY total_sold DESC
LIMIT 10;
SELECT
    d.year,
    d.month,
    SUM(f.total_amount) AS monthly_sales
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.month
ORDER BY d.year, d.month;
SELECT
    d.date_id,
    SUM(f.total_amount) AS daily_sales
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
WHERE d.month = 7 AND d.year = 2025
GROUP BY d.date_id
ORDER BY d.date_id;
SELECT
    d.year,
    d.quarter,
    SUM(f.total_amount) AS quarterly_sales
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.quarter
ORDER BY d.year, d.quarter;
