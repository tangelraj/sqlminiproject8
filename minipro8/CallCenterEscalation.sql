-- Agents and Supervisors (Employee Hierarchy)
CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    role VARCHAR(20),  -- 'Agent', 'Supervisor', 'Manager'
    reports_to INT     -- FK to emp_id
);

-- Support Tickets
CREATE TABLE tickets (
    ticket_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    issue VARCHAR(255),
    created_at TIMESTAMP,
    resolved_at TIMESTAMP
);

-- Support Interactions (Escalation Steps)
CREATE TABLE interactions (
    interaction_id INT PRIMARY KEY,
    ticket_id INT,
    emp_id INT,
    interaction_time TIMESTAMP,
    notes TEXT,
    FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id),
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id)
);
WITH RECURSIVE escalation_flow AS (
    SELECT
        e.emp_id,
        e.emp_name,
        e.role,
        e.reports_to,
        e.emp_name  AS path,
        0 AS level
    FROM employees e
    WHERE e.reports_to IS NULL  -- Top-most: Manager

    UNION ALL

    SELECT
        e.emp_id,
        e.emp_name,
        e.role,
        e.reports_to,
        CONCAT(ef.path, ' → ', e.emp_name),
        ef.level + 1
    FROM employees e
    JOIN escalation_flow ef ON e.reports_to = ef.emp_id
)
SELECT * FROM escalation_flow ORDER BY level, emp_id;
SELECT
    ticket_id,
    emp_id,
    interaction_time,
    ROW_NUMBER() OVER (PARTITION BY ticket_id ORDER BY interaction_time) AS step_number
FROM interactions;
WITH agent_interaction_counts AS (
    SELECT
        emp_id,
        COUNT(*) AS total_interactions
    FROM interactions
    GROUP BY emp_id
),
agents_only AS (
    SELECT * FROM agent_interaction_counts
    WHERE emp_id IN (SELECT emp_id FROM employees WHERE role = 'Agent')
)
SELECT
    e.emp_name,
    a.total_interactions,
    RANK() OVER (ORDER BY a.total_interactions DESC) AS escalation_rank
FROM agents_only a
JOIN employees e ON a.emp_id = e.emp_id;
WITH interaction_ordered AS (
    SELECT
        ticket_id,
        emp_id,
        interaction_time,
        ROW_NUMBER() OVER (PARTITION BY ticket_id ORDER BY interaction_time) AS step_no,
        LAG(interaction_time) OVER (PARTITION BY ticket_id ORDER BY interaction_time) AS prev_time
    FROM interactions
)

SELECT
    ticket_id,
    customer_name,
    issue,
    created_at,
    resolved_at;
   
WITH interaction_steps AS (
    SELECT
        i.ticket_id,
        t.customer_name,
        i.emp_id,
        e.emp_name,
        e.role,
        i.interaction_time,
        ROW_NUMBER() OVER (PARTITION BY i.ticket_id ORDER BY i.interaction_time) AS step_no,
        LAG(i.interaction_time) OVER (PARTITION BY i.ticket_id ORDER BY i.interaction_time) AS prev_time
    FROM interactions i
    JOIN employees e ON i.emp_id = e.emp_id
    JOIN tickets t ON i.ticket_id = t.ticket_id
)
SELECT
    ticket_id,
    customer_name,
    emp_name AS handled_by,
    role,
    step_no,
    interaction_time;
   
