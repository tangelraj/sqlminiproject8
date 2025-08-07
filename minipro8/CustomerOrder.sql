-- Customers Table
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100)
);

-- Order States Table (if hierarchical e.g., "Ordered" → "Shipped" → "Delivered")
CREATE TABLE order_states (
    state_id INT PRIMARY KEY,
    state_name VARCHAR(50),
    parent_state_id INT  -- NULL for root state
);

-- Order Events Table
CREATE TABLE order_events (
    event_id INT PRIMARY KEY,
    customer_id INT,
    order_id INT,
    state_id INT,
    event_time TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (state_id) REFERENCES order_states(state_id)
);
SELECT
    customer_id,
    order_id,
    state_id,
    event_time,
    ROW_NUMBER() OVER (PARTITION BY customer_id, order_id ORDER BY event_time) AS event_sequence
FROM order_events;
SELECT
    customer_id,
    order_id,
    state_id,
    event_time,
    LAG(event_time) OVER (PARTITION BY customer_id, order_id ORDER BY event_time) AS prev_event_time,
    EXTRACT(EPOCH FROM event_time - LAG(event_time) OVER (PARTITION BY customer_id, order_id ORDER BY event_time)) / 60 AS minutes_between_stages
FROM order_events;
WITH RECURSIVE state_hierarchy AS (
    SELECT
        state_id,
        state_name,
        parent_state_id,
        state_name AS full_path,
        0 AS level
    FROM order_states
    WHERE parent_state_id IS NULL

    UNION ALL

    SELECT
        s.state_id,
        s.state_name,
        s.parent_state_id,
        CONCAT(sh.full_path, ' → ', s.state_name),
        sh.level + 1
    FROM order_states s
    JOIN state_hierarchy sh ON s.parent_state_id = sh.state_id
)
SELECT * FROM state_hierarchy ORDER BY full_path;
WITH customer_order_counts AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders
    FROM order_events
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    cu.customer_name,
    total_orders,
    RANK() OVER (ORDER BY total_orders DESC) AS frequency_rank
FROM customer_order_counts c
JOIN customers cu ON c.customer_id = cu.customer_id;
WITH event_sequence AS (
    SELECT
        e.*,
        ROW_NUMBER() OVER (PARTITION BY e.customer_id, e.order_id ORDER BY e.event_time) AS step_no,
        LAG(e.event_time) OVER (PARTITION BY e.customer_id, e.order_id ORDER BY e.event_time) AS prev_time
    FROM order_events e
),
event_with_diff AS (
    SELECT *,
        EXTRACT FROM event_time AS minutes_since_last_step
)
SELECT
    ew.customer_id,
    c.customer_name,
    ew.order_id,
    os.state_name,
    ew.step_no,
    ew.event_time,
    COALESCE(ROUND(ew.minutes_since_last_step, 2), 0) AS time_from_previous_step_minutes
FROM event_with_diff ew
JOIN customers c ON ew.customer_id = c.customer_id
JOIN order_states os ON ew.state_id = os.state_id
ORDER BY ew.customer_id, ew.order_id, ew.step_no;
