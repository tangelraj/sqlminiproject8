-- Categories Table
CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100),
    parent_id INT  -- NULL for top-level categories
);

-- Products Table
CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category_id INT,
    is_available BOOLEAN,
    updated_at DATE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);
WITH RECURSIVE category_tree AS (
    SELECT 
        category_id,
        category_name,
        parent_id,
        0 AS level,
        category_name AS path
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT 
        c.category_id,
        c.category_name,
        c.parent_id,
        ct.level + 1,
        CONCAT(ct.path, ' → ', c.category_name)
    FROM categories c
    JOIN category_tree ct ON c.parent_id = ct.category_id
)
SELECT * FROM category_tree ORDER BY path;
WITH product_counts AS (
    SELECT 
        category_id,
        COUNT(*) AS total_products
    FROM products
    GROUP BY category_id
)
SELECT 
    c.category_name,
    pc.total_products,
    RANK() OVER (ORDER BY pc.total_products DESC) AS rank_by_product_count
FROM product_counts pc
JOIN categories c ON c.category_id = pc.category_id;
-- This tracks changes in category for each product over time
WITH product_history AS (
    SELECT 
        product_id,
        category_id,
        updated_at,
        LAG(category_id) OVER (PARTITION BY product_id ORDER BY updated_at) AS previous_category,
        LEAD(category_id) OVER (PARTITION BY product_id ORDER BY updated_at) AS next_category
    FROM products
)
SELECT 
    product_id,
    category_id AS current_category,
    previous_category,
    next_category,
    updated_at
FROM product_history
WHERE previous_category IS DISTINCT FROM category_id
   OR next_category IS DISTINCT FROM category_id;
WITH availability_summary AS (
    SELECT 
        category_id,
        COUNT(*) AS total_products,
        SUM(CASE WHEN is_available THEN 1 ELSE 0 END) AS available_products,
        SUM(CASE WHEN NOT is_available THEN 1 ELSE 0 END) AS unavailable_products
    FROM products
    GROUP BY category_id
)
SELECT 
    c.category_name,
    a.total_products,
    a.available_products,
    a.unavailable_products,
    ROUND((a.available_products * 100.0) / NULLIF(a.total_products, 0), 2) AS availability_percent
FROM availability_summary a
JOIN categories c ON c.category_id = a.category_id
ORDER BY availability_percent DESC;
WITH RECURSIVE category_hierarchy AS (
    SELECT category_id, category_name, parent_id
    FROM categories
    UNION ALL
    SELECT c.category_id, c.category_name, c.parent_id
    FROM categories c
    JOIN category_hierarchy ch ON c.parent_id = ch.category_id
),
product_aggregation AS (
    SELECT p.category_id, COUNT(*) AS product_count
    FROM products p
    GROUP BY p.category_id
),
category_with_counts AS (
    SELECT 
        ch.category_id,
        ch.category_name,
        SUM(COALESCE(pa.product_count, 0)) AS total_products
    FROM category_hierarchy ch
    LEFT JOIN product_aggregation pa ON ch.category_id = pa.category_id
    GROUP BY ch.category_id, ch.category_name
)
SELECT *
FROM category_with_counts
ORDER BY total_products DESC;
