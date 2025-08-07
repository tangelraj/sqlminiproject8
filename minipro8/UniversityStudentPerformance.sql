-- Students Table
CREATE TABLE students (
    student_id INT PRIMARY KEY,
    name VARCHAR(100),
    department VARCHAR(50),
    batch_year INT
);

-- Subjects Table
CREATE TABLE subjects (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100),
    department VARCHAR(50)
);

-- Exams Table
CREATE TABLE exams (
    exam_id INT PRIMARY KEY,
    exam_date DATE,
    semester INT
);

-- Grades Table (Raw grades, possibly inconsistent)
CREATE TABLE grades (
    grade_id INT PRIMARY KEY,
    student_id INT,
    subject_id INT,
    exam_id INT,
    raw_grade VARCHAR(10), -- A, B, 80, 7.5, etc.
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id),
    FOREIGN KEY (exam_id) REFERENCES exams(exam_id)
);
-- Dimension: Student
CREATE TABLE dim_student (
    student_key INT PRIMARY KEY,
    student_id INT,
    name VARCHAR(100),
    department VARCHAR(50),
    batch_year INT
);

-- Dimension: Subject
CREATE TABLE dim_subject (
    subject_key INT PRIMARY KEY,
    subject_id INT,
    subject_name VARCHAR(100),
    department VARCHAR(50)
);

-- Dimension: Time
CREATE TABLE dim_time (
    time_key INT PRIMARY KEY,
    exam_date DATE,
    year INT,
    month INT,
    semester INT
);

-- Fact Table: Scores
CREATE TABLE fact_scores (
    score_id INT PRIMARY KEY,
    student_key INT,
    subject_key INT,
    time_key INT,
    numeric_score DECIMAL(5,2),  -- Cleaned numeric value
    pass_status BOOLEAN,
    FOREIGN KEY (student_key) REFERENCES dim_student(student_key),
    FOREIGN KEY (subject_key) REFERENCES dim_subject(subject_key),
    FOREIGN KEY (time_key) REFERENCES dim_time(time_key)
);
-- Example cleaning logic for raw grades
-- Assume: A=90, B=80, C=70, etc.

WITH cleaned_grades AS (
    SELECT 
        g.grade_id,
        g.student_id,
        g.subject_id,
        g.exam_id,
        CASE
           
            WHEN raw_grade = 'A' THEN 90
            WHEN raw_grade = 'B' THEN 80
            WHEN raw_grade = 'C' THEN 70
            WHEN raw_grade = 'D' THEN 60
            WHEN raw_grade = 'F' THEN 40
            ELSE NULL
        END AS numeric_score
    FROM grades g
)
SELECT * FROM cleaned_grades;
-- dim_student
INSERT INTO dim_student (student_key, student_id, name, department, batch_year)
SELECT ROW_NUMBER() OVER (), student_id, name, department, batch_year
FROM students;

-- dim_subject
INSERT INTO dim_subject (subject_key, subject_id, subject_name, department)
SELECT ROW_NUMBER() OVER (), subject_id, subject_name, department
FROM subjects;

-- dim_time
INSERT INTO dim_time (time_key, exam_date, year, month, semester)
SELECT ROW_NUMBER() OVER (), exam_date, EXTRACT(YEAR FROM exam_date),
       EXTRACT(MONTH FROM exam_date), semester
FROM exams;
INSERT INTO fact_scores (score_id, student_key, subject_key, time_key, numeric_score, pass_status)
SELECT 
    ROW_NUMBER() OVER () AS score_id,
    ds.student_key,
    dsub.subject_key,
    dt.time_key,
    cg.numeric_score,
    CASE WHEN cg.numeric_score >= 50 THEN TRUE ELSE FALSE END
FROM cleaned_grades cg
JOIN dim_student ds ON ds.student_id = cg.student_id
JOIN dim_subject dsub ON dsub.subject_id = cg.subject_id
JOIN exams e ON e.exam_id = cg.exam_id
JOIN dim_time dt ON dt.exam_date = e.exam_date AND dt.semester = e.semester;
SELECT dt.semester, AVG(f.numeric_score) AS avg_score
FROM fact_scores f
JOIN dim_time dt ON dt.time_key = f.time_key
GROUP BY dt.semester
ORDER BY dt.semester;
SELECT 
    ds.subject_name,
    d.department,
    d.batch_year,
    AVG(f.numeric_score) AS avg_score
FROM fact_scores f
JOIN dim_student d ON d.student_key = f.student_key
GROUP BY d.department, d.batch_year
ORDER BY d.department, d.batch_year;
