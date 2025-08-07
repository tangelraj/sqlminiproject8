CREATE TABLE locations (
    location_id INT PRIMARY KEY,
    location_name VARCHAR(100),
    parent_id INT  -- NULL for regions, parent for states/cities
);

CREATE TABLE sales (
    sale_id INT PRIMARY KEY,
    location_id INT,
    sale_date DATE,
    revenue DECIMAL(10,2),
    FOREIGN KEY (location_id) REFERENCES locations(location_id)
);
WITH RECURSIVE location_hierarchy AS (
    SELECT
        location_id,
        location_name,
        parent_id,
        0 AS level,
        location_name AS full_path
    FROM locations
    WHERE parent_id IS NULL  -- Top-level regions

    UNION ALL

    SELECT
        l.location_id,
        l.location_name,
        l.parent_id,
        h.level + 1,
        CONCAT(h.full_path, ' > ', l.location_name)
    FROM locations l
    JOIN location_hierarchy h ON l.parent_id = h.location_id
)
SELECT * FROM location_hierarchy ORDER BY full_path;
WITH weekly_sales AS (
    SELECT
        location_id,
        DATE_TRUNC('week', sale_date) AS week_start,
        SUM(revenue) AS weekly_revenue
    FROM sales
    GROUP BY location_id, DATE_TRUNC('week', sale_date)
),
monthly_sales AS (
    SELECT
        location_id,
        DATE_TRUNC('month', sale_date) AS month_start,
        SUM(revenue) AS monthly_revenue
    FROM sales
    GROUP BY location_id, DATE_TRUNC('month', sale_date)
)
SELECT * FROM weekly_sales;  -- Or use for dashboard
WITH total_region_sales AS (
    SELECT
        l.location_id,
        l.location_name,
        SUM(s.revenue) AS total_revenue
    FROM sales s
    JOIN locations l ON s.location_id = l.location_id
    WHERE l.parent_id IS NULL
    GROUP BY l.location_id, l.location_name
)
SELECT *,
    RANK() OVER (ORDER BY total_revenue DESC) AS region_rank,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS region_dense_rank
FROM total_region_sales;
WITH weekly_sales AS (
    SELECT
        location_id,
        DATE_TRUNC('week', sale_date) AS week_start,
        SUM(revenue) AS weekly_revenue
    FROM sales
    GROUP BY location_id, DATE_TRUNC('week', sale_date)
),
weekly_with_lag AS (
    SELECT *,
        LAG(weekly_revenue) OVER (PARTITION BY location_id ORDER BY week_start) AS prev_week_revenue,
        weekly_revenue - LAG(weekly_revenue) OVER (PARTITION BY location_id ORDER BY week_start) AS week_change
    FROM weekly_sales
)
SELECT * FROM weekly_with_lag;
WITH region_sales AS (
    SELECT
        l.location_id,
        l.location_name,
        SUM(s.revenue) AS total_revenue
    FROM sales s
    JOIN locations l ON s.location_id = l.location_id
    WHERE l.parent_id IS NULL
    GROUP BY l.location_id, l.location_name
),
ranked_regions AS (
    SELECT *,
        RANK() OVER (ORDER BY total_revenue DESC) AS rank1
    FROM region_sales
)
SELECT *,
    CASE
        WHEN rank1 = 1 THEN 'Top Performer'
        WHEN rank1 <= 3 THEN 'High Performer'
        ELSE 'Normal'
    END AS performance_flag
FROM ranked_regions;
WITH RECURSIVE location_hierarchy AS (
    SELECT location_id, location_name, parent_id, 0 AS level, location_name AS path
    FROM locations WHERE parent_id IS NULL
    UNION ALL
    SELECT l.location_id, l.location_name, l.parent_id, h.level + 1,
           CONCAT(h.path, ' > ', l.location_name)
    FROM locations l JOIN location_hierarchy h ON l.parent_id = h.location_id
),
weekly_sales AS (
    SELECT location_id, DATE_TRUNC('week', sale_date) AS week_start, SUM(revenue) AS weekly_revenue
    FROM sales
    GROUP BY location_id, DATE_TRUNC('week', sale_date)
),
weekly_with_lag AS (
    SELECT *,
        LAG(weekly_revenue) OVER (PARTITION BY location_id ORDER BY week_start) AS prev_week_revenue,
        weekly_revenue - LAG(weekly_revenue) OVER (PARTITION BY location_id ORDER BY week_start) AS revenue_change
    FROM weekly_sales
),
region_summary AS (
    SELECT l.location_id, l.location_name, SUM(s.revenue) AS total_revenue
    FROM sales s JOIN locations l ON s.location_id = l.location_id
    WHERE l.parent_id IS NULL
    GROUP BY l.location_id, l.location_name
),
ranked_regions AS (
    SELECT *, RANK() OVER (ORDER BY total_revenue DESC) AS region_rank
    FROM region_summary
)
SELECT r.location_name AS region,
       r.total_revenue,
       r.region_rank,
       CASE
         WHEN region_rank = 1 THEN 'Top Performer'
         WHEN region_rank <= 3 THEN 'High Performer'
         ELSE 'Normal'
       END AS performance_flag
FROM ranked_regions r;
