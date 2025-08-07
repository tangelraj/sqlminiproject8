CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    manager_id INT,
    designation VARCHAR(50),
    start_date DATE
);
WITH RECURSIVE org_chart AS (
    SELECT 
        emp_id,
        emp_name,
        manager_id,
        designation,
        1 AS level,
        CAST(emp_name AS VARCHAR(1000)) AS path
    FROM employees
    WHERE manager_id IS NULL  -- Top-level (e.g., CEO)

    UNION ALL

    SELECT 
        e.emp_id,
        e.emp_name,
        e.manager_id,
        e.designation,
        oc.level + 1,
        CONCAT(oc.path, ' → ', e.emp_name)
    FROM employees e
    JOIN org_chart oc ON e.manager_id = oc.emp_id
)
SELECT * FROM org_chart
ORDER BY path;
SELECT 
    manager_id,
    emp_name,
    ROW_NUMBER() OVER (PARTITION BY manager_id ORDER BY emp_name) AS report_order
FROM employees
WHERE manager_id IS NOT NULL;
SELECT 
    manager_id,
    COUNT(emp_id) AS total_reports,
    RANK() OVER (ORDER BY COUNT(emp_id) DESC) AS manager_rank
FROM employees
WHERE manager_id IS NOT NULL
GROUP BY manager_id;
SELECT 
    m.emp_name AS manager_name,
    sub.total_reports,
    sub.manager_rank
FROM (
    SELECT 
        manager_id,
        COUNT(emp_id) AS total_reports,
        RANK() OVER (ORDER BY COUNT(emp_id) DESC) AS manager_rank
    FROM employees
    WHERE manager_id IS NOT NULL
    GROUP BY manager_id
) sub
JOIN employees m ON sub.manager_id = m.emp_id;
SELECT 
    emp_id,
    emp_name,
    designation,
    start_date,
    LAG(manager_id) OVER (PARTITION BY emp_id ORDER BY start_date) AS prev_manager,
    LEAD(manager_id) OVER (PARTITION BY emp_id ORDER BY start_date) AS next_manager
FROM employees;
