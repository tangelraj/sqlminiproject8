-- Customers table
CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    dob DATE,
    gender CHAR(1),
    contact_info VARCHAR(150)
);

-- Branches table
CREATE TABLE oltp_branches (
    branch_id INT PRIMARY KEY,
    branch_name VARCHAR(100),
    location VARCHAR(100)
);

-- Loans table
CREATE TABLE oltp_loans (
    loan_id INT PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    loan_type VARCHAR(50),
    principal_amount DECIMAL(12,2),
    interest_rate DECIMAL(5,2),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES oltp_customers(customer_id),
    FOREIGN KEY (branch_id) REFERENCES oltp_branches(branch_id)
);

-- Payments table
CREATE TABLE oltp_payments (
    payment_id INT PRIMARY KEY,
    loan_id INT,
    payment_date DATE,
    amount DECIMAL(10,2),
    status VARCHAR(20),
    FOREIGN KEY (loan_id) REFERENCES oltp_loans(loan_id)
);
-- Dimension: Customers
CREATE TABLE dim_customer (
    customer_key INT PRIMARY KEY,
    customer_id INT,
    name VARCHAR(100),
    gender CHAR(1),
    age INT
);

-- Dimension: Branches
CREATE TABLE dim_branch (
    branch_key INT PRIMARY KEY,
    branch_id INT,
    branch_name VARCHAR(100),
    location VARCHAR(100)
);

-- Dimension: Loan Product
CREATE TABLE dim_loan_product (
    loan_product_key INT PRIMARY KEY,
    loan_type VARCHAR(50),
    interest_rate DECIMAL(5,2)
);

-- Fact Table: Loans
CREATE TABLE fact_loans (
    loan_fact_key INT PRIMARY KEY,
    loan_id INT,
    customer_key INT,
    branch_key INT,
    loan_product_key INT,
    principal_amount DECIMAL(12,2),
    total_paid DECIMAL(12,2),
    default_flag BOOLEAN,
    loan_status VARCHAR(20),
    loan_start_date DATE,
    loan_end_date DATE,
    duration_months INT,
    FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    FOREIGN KEY (branch_key) REFERENCES dim_branch(branch_key),
    FOREIGN KEY (loan_product_key) REFERENCES dim_loan_product(loan_product_key)
);
-- 1. Transform Customer Data
INSERT INTO dim_customer (customer_key, customer_id, name, gender, age)
SELECT 
    ROW_NUMBER() OVER (), 
    customer_id, 
    name, 
    gender, 
    FLOOR(DATEDIFF(CURDATE(), dob)/365) AS age
FROM oltp_customers;

-- 2. Transform Branch Data
INSERT INTO dim_branch (branch_key, branch_id, branch_name, location)
SELECT 
    ROW_NUMBER() OVER (), 
    branch_id, 
    branch_name, 
    location
FROM oltp_branches;

-- 3. Transform Loan Products
INSERT INTO dim_loan_product (loan_product_key, loan_type, interest_rate)
SELECT DISTINCT 
    ROW_NUMBER() OVER (), 
    loan_type, 
    interest_rate
FROM oltp_loans;

-- 4. Load Fact Table with Aggregates
INSERT INTO fact_loans (
    loan_fact_key,
    loan_id,
    customer_key,
    branch_key,
    loan_product_key,
    principal_amount,
    total_paid,
    default_flag,
    loan_status,
    loan_start_date,
    loan_end_date,
    duration_months
)
SELECT 
    ROW_NUMBER() OVER (),
    l.loan_id,
    dc.customer_key,
    db.branch_key,
    dp.loan_product_key,
    l.principal_amount,
    COALESCE(SUM(p.amount), 0),
    CASE 
        WHEN l.status = 'defaulted' THEN TRUE 
        ELSE FALSE 
    END,
    l.status,
    l.start_date,
    l.end_date,
    TIMESTAMPDIFF(MONTH, l.start_date, l.end_date)
FROM oltp_loans l
JOIN dim_customer dc ON l.customer_id = dc.customer_id
JOIN dim_branch db ON l.branch_id = db.branch_id
JOIN dim_loan_product dp ON l.loan_type = dp.loan_type AND l.interest_rate = dp.interest_rate
LEFT JOIN oltp_payments p ON l.loan_id = p.loan_id
GROUP BY l.loan_id, dc.customer_key, db.branch_key, dp.loan_product_key, 
         l.principal_amount, l.status, l.start_date, l.end_date;
SELECT 
    db.branch_name,
    COUNT(CASE WHEN fl.default_flag THEN 1 END) AS defaulted_loans,
    COUNT(*) AS total_loans,
    ROUND(COUNT(CASE WHEN fl.default_flag THEN 1 END) * 100.0 / COUNT(*), 2) AS default_rate_percent
FROM fact_loans fl
JOIN dim_branch db ON fl.branch_key = db.branch_key
GROUP BY db.branch_name
ORDER BY default_rate_percent DESC;
SELECT 
    dp.loan_type,
    COUNT(*) AS total_loans,
    ROUND(AVG(fl.principal_amount), 2) AS avg_loan_amount,
    ROUND(AVG(fl.total_paid), 2) AS avg_repayment,
    ROUND(SUM(fl.total_paid) / SUM(fl.principal_amount) * 100, 2) AS repayment_ratio_percent
FROM fact_loans fl
JOIN dim_loan_product dp ON fl.loan_product_key = dp.loan_product_key
GROUP BY dp.loan_type
ORDER BY repayment_ratio_percent DESC;
SELECT 
    CASE 
        WHEN age < 30 THEN 'Under 30'
        WHEN age BETWEEN 30 AND 50 THEN '30-50'
        ELSE 'Above 50'
    END AS age_group,
    COUNT(*) AS total_loans,
    COUNT(CASE WHEN default_flag THEN 1 END) AS defaulted_loans,
    ROUND(COUNT(CASE WHEN default_flag THEN 1 END)*100.0 / COUNT(*), 2) AS default_rate_percent
FROM fact_loans fl
JOIN dim_customer dc ON fl.customer_key = dc.customer_key
GROUP BY age_group;
