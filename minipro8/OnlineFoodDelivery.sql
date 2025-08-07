-- Customers
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    phone VARCHAR(15),
    email VARCHAR(100),
    location_id INT
);

-- Locations
CREATE TABLE locations (
    location_id INT PRIMARY KEY,
    city VARCHAR(50),
    region VARCHAR(50),
    zipcode VARCHAR(10)
);

-- Restaurants
CREATE TABLE restaurants (
    restaurant_id INT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(50),
    location_id INT
);

-- Drivers
CREATE TABLE drivers (
    driver_id INT PRIMARY KEY,
    name VARCHAR(100),
    vehicle_number VARCHAR(20)
);

-- Orders
CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    restaurant_id INT,
    driver_id INT,
    order_time DATETIME,
    delivery_time DATETIME,
    total_cost DECIMAL(10, 2),
    food_category VARCHAR(50),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (restaurant_id) REFERENCES restaurants(restaurant_id),
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id)
);
-- dim_time
CREATE TABLE dim_time (
    time_id INT PRIMARY KEY AUTO_INCREMENT,
    full_date DATE,
    day INT,
    month INT,
    year INT,
    quarter INT,
    weekday VARCHAR(10)
);

-- dim_location
CREATE TABLE dim_location (
    location_id INT PRIMARY KEY,
    city VARCHAR(50),
    region VARCHAR(50),
    zipcode VARCHAR(10)
);

-- dim_customer
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    phone VARCHAR(15),
    email VARCHAR(100),
    location_id INT,
    FOREIGN KEY (location_id) REFERENCES dim_location(location_id)
);

-- dim_driver
CREATE TABLE dim_driver (
    driver_id INT PRIMARY KEY,
    name VARCHAR(100),
    vehicle_number VARCHAR(20)
);

-- dim_restaurant
CREATE TABLE dim_restaurant (
    restaurant_id INT PRIMARY KEY,
    name VARCHAR(100),
    location_id INT,
    category VARCHAR(50),
    FOREIGN KEY (location_id) REFERENCES dim_location(location_id)
);

-- dim_food_category
CREATE TABLE dim_food_category (
    category_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(50)
);

-- fact_deliveries
CREATE TABLE fact_deliveries (
    delivery_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    customer_id INT,
    driver_id INT,
    restaurant_id INT,
    food_category_id INT,
    time_id INT,
    total_cost DECIMAL(10,2),
    delivery_duration_minutes INT,
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (driver_id) REFERENCES dim_driver(driver_id),
    FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
    FOREIGN KEY (food_category_id) REFERENCES dim_food_category(category_id),
    FOREIGN KEY (time_id) REFERENCES dim_time(time_id)
);
-- Clean and insert into dim_time
INSERT INTO dim_time (full_date, day, month, year, quarter, weekday)
SELECT DISTINCT
    DATE(order_time),
    DAY(order_time),
    MONTH(order_time),
    YEAR(order_time),
    QUARTER(order_time),
    DAYNAME(order_time)
FROM orders;

-- Clean and insert food categories
INSERT INTO dim_food_category (name)
SELECT DISTINCT food_category FROM orders;

-- ETL for fact_deliveries
INSERT INTO fact_deliveries (
    order_id, customer_id, driver_id, restaurant_id, food_category_id, time_id, total_cost, delivery_duration_minutes
)
SELECT 
    o.order_id,
    o.customer_id,
    o.driver_id,
    o.restaurant_id,
    fc.category_id,
    dt.time_id,
    o.total_cost,
    TIMESTAMPDIFF(MINUTE, o.order_time, o.delivery_time)
FROM orders o
JOIN dim_time dt ON dt.full_date = DATE(o.order_time)
JOIN dim_food_category fc ON fc.name = o.food_category;
SELECT 
    l.region,
    AVG(f.delivery_duration_minutes) AS avg_delivery_time
FROM fact_deliveries f
JOIN dim_customer c ON f.customer_id = c.customer_id
JOIN dim_location l ON c.location_id = l.location_id
GROUP BY l.region;
SELECT 
    dt.month,
    fc.name AS category,
    COUNT(*) AS order_count,
    SUM(f.total_cost) AS total_revenue
FROM fact_deliveries f
JOIN dim_time dt ON f.time_id = dt.time_id
JOIN dim_food_category fc ON f.food_category_id = fc.category_id
GROUP BY dt.month, fc.name
ORDER BY dt.month;
SELECT 
    l.city,
    COUNT(*) AS total_orders,
    AVG(f.delivery_duration_minutes) AS avg_delivery_time,
    SUM(f.total_cost) AS total_revenue
FROM fact_deliveries f
JOIN dim_customer c ON f.customer_id = c.customer_id
JOIN dim_location l ON c.location_id = l.location_id
GROUP BY l.city;
SELECT 
    r.name AS restaurant,
    r.category,
    COUNT(*) AS total_orders,
    AVG(f.total_cost) AS avg_order_value
FROM fact_deliveries f
JOIN dim_restaurant r ON f.restaurant_id = r.restaurant_id
GROUP BY r.name, r.category;
