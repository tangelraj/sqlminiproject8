CREATE TABLE patients (
    patient_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    birth_date DATE
);

CREATE TABLE doctors (
    doctor_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    specialty VARCHAR(100),
    department_id INT
);

CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    name VARCHAR(100)
);

CREATE TABLE appointments (
    appointment_id SERIAL PRIMARY KEY,
    patient_id INT REFERENCES patients(patient_id),
    doctor_id INT REFERENCES doctors(doctor_id),
    department_id INT REFERENCES departments(department_id),
    appointment_time TIMESTAMP,
    checkin_time TIMESTAMP,
    checkout_time TIMESTAMP
);
CREATE TABLE fact_visits (
    visit_id SERIAL PRIMARY KEY,
    patient_id INT,
    doctor_id INT,
    department_id INT,
    time_id INT,
    wait_time_minutes INT,
    visit_duration_minutes INT
);
CREATE TABLE dim_time (
    time_id SERIAL PRIMARY KEY,
    date DATE,
    day INT,
    month INT,
    year INT,
    weekday VARCHAR(10)
);
CREATE TABLE dim_doctor (
    doctor_id INT PRIMARY KEY,
    name VARCHAR(100),
    specialty VARCHAR(100),
    department_id INT
);
CREATE TABLE dim_patient (
    patient_id INT PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    birth_date DATE
);
-- Populate dim_time
INSERT INTO dim_time (date, day, month, year, weekday)
SELECT DISTINCT 
    DATE(appointment_time),
    EXTRACT(DAY FROM appointment_time),
    EXTRACT(MONTH FROM appointment_time),
    EXTRACT(YEAR FROM appointment_time),
    TO_CHAR(appointment_time, 'Day')
FROM appointments;

-- Populate dim_doctor
INSERT INTO dim_doctor
SELECT DISTINCT doctor_id, name, specialty, department_id
FROM doctors;

-- Populate dim_patient
INSERT INTO dim_patient
SELECT DISTINCT patient_id, name, gender, birth_date
FROM patients;

-- Populate fact_visits
INSERT INTO fact_visits (patient_id, doctor_id, department_id, time_id, wait_time_minutes, visit_duration_minutes)
SELECT 
    a.patient_id,
    a.doctor_id,
    a.department_id,
    dt.time_id
FROM appointments a
JOIN dim_time dt ON DATE(a.appointment_time) = dt.date;
SELECT 
    d.name AS doctor_name,
    ROUND(AVG(f.wait_time_minutes), 2) AS avg_wait_time
FROM fact_visits f
JOIN dim_doctor d ON f.doctor_id = d.doctor_id
GROUP BY d.name
ORDER BY avg_wait_time DESC;
SELECT 
    dep.name AS department_name,
    COUNT(*) AS total_visits
FROM fact_visits f
JOIN departments dep ON f.department_id = dep.department_id
GROUP BY dep.name
ORDER BY total_visits DESC;
SELECT * FROM appointments
WHERE appointment_time BETWEEN '2025-01-01' AND '2025-01-31';
