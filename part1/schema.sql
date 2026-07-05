-- ============================================================
-- schema.sql
-- Student Academic Records System (SARS) — Part 1
-- BCNF-normalized schema (decomposed from the flat StudentRecords table)
-- Compatible with PostgreSQL or MySQL syntax.
-- ============================================================

-- Advisors: resolves the student_id -> advisor_name -> advisor_email
-- transitive dependency. advisor_name is used as the natural key here
-- because that is the determinant given in the FDs; in a real production
-- system a surrogate advisor_id would be preferred in case two advisors
-- share a name.
CREATE TABLE Advisors (
    advisor_name  VARCHAR(100) PRIMARY KEY,
    advisor_email VARCHAR(150) NOT NULL UNIQUE
);

-- Instructors: resolves the course_code -> instructor_name -> instructor_email
-- transitive dependency, same reasoning as Advisors above.
CREATE TABLE Instructors (
    instructor_name  VARCHAR(100) PRIMARY KEY,
    instructor_email VARCHAR(150) NOT NULL UNIQUE
);

-- Students: resolves the partial dependencies student_id -> student_name,
-- student_id -> department, student_id -> advisor_name.
CREATE TABLE Students (
    student_id   INT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    department   VARCHAR(100) NOT NULL,
    advisor_name VARCHAR(100),
    FOREIGN KEY (advisor_name) REFERENCES Advisors(advisor_name)
);

-- Courses: resolves the partial dependencies course_code -> course_name,
-- course_code -> instructor_name.
CREATE TABLE Courses (
    course_code     VARCHAR(10) PRIMARY KEY,
    course_name     VARCHAR(150) NOT NULL,
    instructor_name VARCHAR(100),
    FOREIGN KEY (instructor_name) REFERENCES Instructors(instructor_name)
);

-- Enrollments: the associative table. marks_obtained and enrollment_year
-- are fully dependent on the whole composite key (student_id, course_code),
-- so this table has no partial dependencies. This also fixes the original
-- anomalies: an advisor's email can now be updated in one row (Advisors),
-- deleting a student's last enrollment no longer removes course data
-- (Courses/Students are separate), and a course can exist before any
-- student enrolls in it (Courses does not require an enrollment row).
CREATE TABLE Enrollments (
    student_id      INT NOT NULL,
    course_code     VARCHAR(10) NOT NULL,
    enrollment_year INT NOT NULL DEFAULT 2026,
    marks_obtained  DECIMAL(5,2) CHECK (marks_obtained BETWEEN 0 AND 100),
    PRIMARY KEY (student_id, course_code),
    FOREIGN KEY (student_id) REFERENCES Students(student_id),
    FOREIGN KEY (course_code) REFERENCES Courses(course_code)
);
