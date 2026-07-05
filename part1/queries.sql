-- ============================================================
-- queries.sql
-- Student Academic Records System (SARS) — Part 1
-- Task 1.3 (Data Manipulation), Task 1.4 (Advanced Querying),
-- Task 1.5 (Transactions and Isolation)
-- ============================================================

-- ------------------------------------------------------------
-- Task 1.3a — Insert at least three students, two courses,
-- and two advisors into the normalized tables.
-- ------------------------------------------------------------

INSERT INTO Advisors (advisor_name, advisor_email) VALUES
('Dr. Anita Rao',   'anita.rao@univ.edu'),
('Dr. Sameer Khan',  'sameer.khan@univ.edu');

INSERT INTO Instructors (instructor_name, instructor_email) VALUES
('Prof. Lena Fox',      'lena.fox@univ.edu'),
('Prof. Omar Siddiqui', 'omar.siddiqui@univ.edu');

INSERT INTO Courses (course_code, course_name, instructor_name) VALUES
('CS101', 'Introduction to Programming', 'Prof. Lena Fox'),
('CS202', 'Data Structures',             'Prof. Omar Siddiqui'),
('CS404', 'Advanced Databases',          'Prof. Omar Siddiqui');

INSERT INTO Students (student_id, student_name, department, advisor_name) VALUES
(1, 'Riya Sharma', 'Computer Science', 'Dr. Anita Rao'),
(2, 'Karan Mehta',  'Computer Science', 'Dr. Sameer Khan'),
(3, 'Neha Verma',   'Computer Science', 'Dr. Anita Rao');

INSERT INTO Enrollments (student_id, course_code, enrollment_year, marks_obtained) VALUES
(1, 'CS101', 2025, 78),
(2, 'CS101', 2025, 30),
(3, 'CS202', 2025, 85);

-- ------------------------------------------------------------
-- Task 1.3b — Update one instructor's email via an UPDATE
-- targeting exactly one row through its primary key.
-- ------------------------------------------------------------

UPDATE Instructors
SET instructor_email = 'lena.fox.updated@univ.edu'
WHERE instructor_name = 'Prof. Lena Fox';

-- ------------------------------------------------------------
-- Task 1.3c — Delete all enrollment records with marks_obtained
-- below 35, without removing the student or course records.
-- ------------------------------------------------------------

DELETE FROM Enrollments
WHERE marks_obtained < 35;

-- ------------------------------------------------------------
-- Task 1.3d — Remove all rows from the old flat table.
--
-- DELETE (without a WHERE clause) is used instead of TRUNCATE
-- because DELETE is a DML statement that respects BEGIN/COMMIT/
-- ROLLBACK in every major database engine. TRUNCATE's behaviour
-- varies by engine: in MySQL, TRUNCATE is treated as DDL and
-- implicitly commits any open transaction, making it non-rollback-
-- safe; in PostgreSQL, TRUNCATE is transactional and can be rolled
-- back. Since the safest, portable, transaction-controlled choice
-- for a bulk removal that must work identically across database
-- engines is the one guaranteed to be transactional everywhere,
-- DELETE is the correct choice here.
-- ------------------------------------------------------------

DELETE FROM StudentRecords;

-- ------------------------------------------------------------
-- Task 1.4a — Students enrolled in CS101, CS202, or CS303 (IN)
-- ------------------------------------------------------------

SELECT s.student_name, c.course_name
FROM Students s
JOIN Enrollments e ON s.student_id = e.student_id
JOIN Courses c ON e.course_code = c.course_code
WHERE c.course_code IN ('CS101', 'CS202', 'CS303');

-- ------------------------------------------------------------
-- Task 1.4b — marks_obtained between 60 and 85 inclusive AND
-- advisor_email is not null (BETWEEN, IS NOT NULL)
-- ------------------------------------------------------------

SELECT s.student_name, e.marks_obtained
FROM Students s
JOIN Enrollments e ON s.student_id = e.student_id
JOIN Advisors a ON s.advisor_name = a.advisor_name
WHERE e.marks_obtained BETWEEN 60 AND 85
  AND a.advisor_email IS NOT NULL;

-- ------------------------------------------------------------
-- Task 1.4c — Per-department average/min/max marks, only
-- departments where average marks exceed 55 (GROUP BY, HAVING)
-- ------------------------------------------------------------

SELECT s.department,
       AVG(e.marks_obtained) AS avg_marks,
       MIN(e.marks_obtained) AS min_marks,
       MAX(e.marks_obtained) AS max_marks
FROM Students s
JOIN Enrollments e ON s.student_id = e.student_id
GROUP BY s.department
HAVING AVG(e.marks_obtained) > 55;

-- ------------------------------------------------------------
-- Task 1.4d — INNER JOIN vs LEFT JOIN
-- ------------------------------------------------------------

-- INNER JOIN: only students who have at least one enrollment
SELECT s.student_name, c.course_name, e.marks_obtained
FROM Students s
INNER JOIN Enrollments e ON s.student_id = e.student_id
INNER JOIN Courses c ON e.course_code = c.course_code;

-- LEFT JOIN: all students appear; unenrolled students show course_name = NULL
SELECT s.student_name, c.course_name, e.marks_obtained
FROM Students s
LEFT JOIN Enrollments e ON s.student_id = e.student_id
LEFT JOIN Courses c ON e.course_code = c.course_code;

-- ------------------------------------------------------------
-- Task 1.4e — Correlated subquery: students who scored above
-- their own department's average marks
-- ------------------------------------------------------------

SELECT s.student_name, e.marks_obtained
FROM Students s
JOIN Enrollments e ON s.student_id = e.student_id
WHERE e.marks_obtained > (
    SELECT AVG(e2.marks_obtained)
    FROM Enrollments e2
    JOIN Students s2 ON e2.student_id = s2.student_id
    WHERE s2.department = s.department
);

-- ------------------------------------------------------------
-- Task 1.4f — student_id values enrolled in 2024 but not 2025 (EXCEPT)
-- ------------------------------------------------------------

SELECT student_id FROM Enrollments WHERE enrollment_year = 2024
EXCEPT
SELECT student_id FROM Enrollments WHERE enrollment_year = 2025;

-- ------------------------------------------------------------
-- Task 1.4g — Correlated subquery: second-highest scorer per
-- department (departments with only one student excluded)
-- ------------------------------------------------------------

SELECT s.department, s.student_name, e.marks_obtained
FROM Students s
JOIN Enrollments e ON s.student_id = e.student_id
WHERE e.marks_obtained = (
    SELECT MAX(e2.marks_obtained)
    FROM Enrollments e2
    JOIN Students s2 ON e2.student_id = s2.student_id
    WHERE s2.department = s.department
      AND e2.marks_obtained < (
          SELECT MAX(e3.marks_obtained)
          FROM Enrollments e3
          JOIN Students s3 ON e3.student_id = s3.student_id
          WHERE s3.department = s.department
      )
);

-- ------------------------------------------------------------
-- Task 1.4h — Window functions: ROW_NUMBER, RANK, DENSE_RANK
-- side by side, per department, ordered by marks_obtained desc
-- ------------------------------------------------------------

SELECT s.department,
       s.student_name,
       e.marks_obtained,
       ROW_NUMBER() OVER (PARTITION BY s.department ORDER BY e.marks_obtained DESC) AS row_num,
       RANK()       OVER (PARTITION BY s.department ORDER BY e.marks_obtained DESC) AS rank_val,
       DENSE_RANK() OVER (PARTITION BY s.department ORDER BY e.marks_obtained DESC) AS dense_rank_val
FROM Students s
JOIN Enrollments e ON s.student_id = e.student_id;

-- ------------------------------------------------------------
-- Task 1.5a — Transaction that moves a student from CS101 to
-- CS404, rolling back if the insert fails
-- ------------------------------------------------------------

BEGIN;

DELETE FROM Enrollments
WHERE student_id = 1 AND course_code = 'CS101';

INSERT INTO Enrollments (student_id, course_code, enrollment_year, marks_obtained)
VALUES (1, 'CS404', 2025, NULL);

-- If the INSERT above violates a constraint (e.g. CS404 does not exist,
-- or a duplicate key), the statement fails and the whole transaction
-- should be rolled back so the earlier DELETE is undone too:
-- ROLLBACK;
-- Otherwise, once both statements succeed:
COMMIT;
