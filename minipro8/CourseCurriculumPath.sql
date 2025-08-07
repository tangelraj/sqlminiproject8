-- Courses table
CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100),
    type VARCHAR(20), -- 'Required' or 'Elective'
    prerequisite_id INT NULL REFERENCES courses(course_id)
);

-- Students
CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100)
);

-- Course Enrollments
CREATE TABLE enrollments (
    enrollment_id INT PRIMARY KEY,
    student_id INT REFERENCES students(student_id),
    course_id INT REFERENCES courses(course_id),
    enrollment_date DATE,
    completion_date DATE
);
WITH RECURSIVE course_path AS (
    SELECT 
        course_id,
        course_name,
        prerequisite_id,
        1 AS level,
        CAST(course_name AS VARCHAR(500)) AS path
    FROM courses
    WHERE prerequisite_id IS NULL

    UNION ALL

    SELECT 
        c.course_id,
        c.course_name,
        c.prerequisite_id,
        cp.level + 1,
        cp.path || ' → ' || c.course_name
    FROM courses c
    JOIN course_path cp ON c.prerequisite_id = cp.course_id
)
SELECT * FROM course_path
ORDER BY path;
SELECT 
    course_id,
    course_name,
    type,
    RANK() OVER (ORDER BY CASE WHEN type = 'Required' THEN 1 ELSE 2 END, course_name) AS priority_rank
FROM courses;
WITH ordered_courses AS (
    SELECT 
        course_id,
        course_name,
        prerequisite_id,
        RANK() OVER (ORDER BY prerequisite_id, course_name) AS course_order
    FROM courses
)
SELECT 
    course_id,
    course_name,
    LEAD(course_name) OVER (ORDER BY course_order) AS next_suggested_course
FROM ordered_courses;
WITH student_progress AS (
    SELECT 
        s.student_id,
        s.student_name,
        c.course_id,
        c.course_name,
        e.enrollment_date,
        e.completion_date,
        ROW_NUMBER() OVER (PARTITION BY s.student_id ORDER BY e.enrollment_date) AS course_sequence
    FROM students s
    JOIN enrollments e ON s.student_id = e.student_id
    JOIN courses c ON e.course_id = c.course_id
)
SELECT * FROM student_progress
ORDER BY student_id, course_sequence;
SELECT 
    s.student_id,
    s.student_name,
    COUNT(e.course_id) AS courses_completed,
    (COUNT(e.course_id) * 100.0 / (SELECT COUNT(*) FROM courses))::DECIMAL(5,2) AS progress_percent
FROM students s
JOIN enrollments e ON s.student_id = e.student_id
GROUP BY s.student_id, s.student_name;
