create database employeepromotion;

use employeepromotion;
CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    manager_id INT,
    hire_date DATE
);

CREATE TABLE promotions (
    promo_id INT PRIMARY KEY,
    emp_id INT,
    role VARCHAR(100),
    salary DECIMAL(10, 2),
    promo_date DATE,
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id)
);
SELECT
    emp_id,
    role,
    salary,
    promo_date,
    ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY promo_date) AS promo_rank
FROM promotions;
SELECT
    emp_id,
    role AS current_role,
    salary AS current_salary,
    promo_date,
    LEAD(role) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_role,
    LEAD(salary) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_salary
FROM promotions;
SELECT
    emp_id,
    role AS current_role,
    promo_date AS current_promo_date,
    LEAD(promo_date) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_promo_date,
    DATEDIFF(
        LEAD(promo_date) OVER (PARTITION BY emp_id ORDER BY promo_date),
        promo_date
    ) AS days_between_promos
FROM promotions;
WITH RECURSIVE emp_hierarchy AS (
    SELECT
        emp_id,
        emp_name,
        manager_id,
        1 AS level
    FROM employees
    WHERE manager_id IS NULL  -- Top-level manager

    UNION ALL

    SELECT
        e.emp_id,
        e.emp_name,
        e.manager_id,
        h.level + 1
    FROM employees e
    JOIN emp_hierarchy h ON e.manager_id = h.emp_id
)
SELECT * FROM emp_hierarchy ORDER BY level, manager_id;
WITH first_last_promo AS (
    SELECT
        emp_id,
        MIN(promo_date) AS first_promo,
        MAX(promo_date) AS last_promo,
        COUNT(*) AS promo_count
    FROM promotions
    GROUP BY emp_id
    HAVING COUNT(*) > 1
),
promo_duration AS (
    SELECT
        emp_id,
        DATEDIFF(last_promo, first_promo) AS total_days,
        promo_count
    FROM first_last_promo
)
SELECT
    emp_id,
    total_days,
    promo_count,
    RANK() OVER (ORDER BY total_days ASC) AS promotion_speed_rank
FROM promo_duration;
WITH ordered_promos AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY promo_date) AS promo_rank,
        LEAD(promo_date) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_promo_date
    FROM promotions
),
promo_durations AS (
    SELECT
        emp_id,
        promo_date AS current_promo_date,
        next_promo_date,
        DATEDIFF(next_promo_date, promo_date) AS days_between_promos
    FROM ordered_promos
    WHERE next_promo_date IS NOT NULL
),
fast_promotions AS (
    SELECT
        emp_id,
        SUM(days_between_promos) AS total_days,
        COUNT(*) + 1 AS promo_count
    FROM promo_durations
    GROUP BY emp_id
)
SELECT
    e.emp_id,
    e.emp_name,
    f.total_days,
    f.promo_count,
    RANK() OVER (ORDER BY f.total_days) AS fast_track_rank
FROM fast_promotions f
JOIN employees e ON e.emp_id = f.emp_id;
drop database employeepromotion;