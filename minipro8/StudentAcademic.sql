-- Students Table
CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100)
);

-- Courses Table
CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100),
    prerequisite_id INT  -- self-referencing FK
);

-- Exams Table
CREATE TABLE exams (
    exam_id INT PRIMARY KEY,
    student_id INT,
    course_id INT,
    semester INT,
    exam_date DATE,
    marks_obtained DECIMAL(5,2),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
);
SELECT
    course_id,
    student_id,
    marks_obtained,
    RANK() OVER (PARTITION BY course_id ORDER BY marks_obtained DESC) AS rank_in_course
FROM exams;
SELECT
    student_id,
    course_id,
    exam_date,
    ROW_NUMBER() OVER (PARTITION BY student_id, course_id ORDER BY exam_date) AS attempt_no
FROM exams;
SELECT
    student_id,
    course_id,
    semester,
    marks_obtained,
    LAG(marks_obtained) OVER (PARTITION BY student_id, course_id ORDER BY semester) AS prev_sem_marks,
    LEAD(marks_obtained) OVER (PARTITION BY student_id, course_id ORDER BY semester) AS next_sem_marks,
    marks_obtained - LAG(marks_obtained) OVER (PARTITION BY student_id, course_id ORDER BY semester) AS diff_from_prev,
    LEAD(marks_obtained) OVER (PARTITION BY student_id, course_id ORDER BY semester) - marks_obtained AS diff_from_next
FROM exams;
WITH subject_avg AS (
    SELECT
        course_id,
        AVG(marks_obtained) AS avg_marks
    FROM exams
    GROUP BY course_id
)
SELECT c.course_name, s.avg_marks
FROM subject_avg s
JOIN courses c ON s.course_id = c.course_id;
WITH semester_avg AS (
    SELECT
        student_id,
        semester,
        AVG(marks_obtained) AS avg_sem_marks
    FROM exams
    GROUP BY student_id, semester
)
SELECT s.student_name, a.semester, a.avg_sem_marks
FROM semester_avg a
JOIN students s ON a.student_id = s.student_id
ORDER BY s.student_id, a.semester;
WITH RECURSIVE course_path AS (
    SELECT
        course_id,
        course_name,
        prerequisite_id,
        course_name AS full_path,
        0 AS level
    FROM courses
    WHERE prerequisite_id IS NULL

    UNION ALL

    SELECT
        c.course_id,
        c.course_name,
        c.prerequisite_id,
        CONCAT(cp.full_path, ' → ', c.course_name),
        cp.level + 1
    FROM courses c
    JOIN course_path cp ON c.prerequisite_id = cp.course_id
)
SELECT * FROM course_path ORDER BY full_path;
WITH attempt_order AS (
    SELECT
        exam_id,
        student_id,
        course_id,
        semester,
        marks_obtained,
        ROW_NUMBER() OVER (PARTITION BY student_id, course_id ORDER BY exam_date) AS attempt_no
    FROM exams
),
rankings AS (
    SELECT
        exam_id,
        RANK() OVER (PARTITION BY course_id, semester ORDER BY marks_obtained DESC) AS subject_rank
    FROM exams
)
SELECT
    e.exam_id,
    s.student_name,
    c.course_name,
    e.semester,
    e.marks_obtained,
    a.attempt_no,
    r.subject_rank
FROM exams e
JOIN students s ON e.student_id = s.student_id
JOIN courses c ON e.course_id = c.course_id
JOIN attempt_order a ON e.exam_id = a.exam_id
JOIN rankings r ON e.exam_id = r.exam_id
ORDER BY e.semester, c.course_name, r.subject_rank;
