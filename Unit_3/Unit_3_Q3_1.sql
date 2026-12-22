-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 3
-- Question Number: 3.1
-- Practical Title: Academic Records: DDL, DML and Constraints
-- DBMS: PostgreSQL 17
--
-- Demonstrates CREATE/ALTER/DROP (a temporary table), INSERT/UPDATE/DELETE,
-- primary and foreign keys, UNIQUE, NOT NULL and CHECK constraints.
-- The guarded invalid INSERT is rejected without stopping the script.

DROP SCHEMA IF EXISTS dbms_u3_q31 CASCADE;
CREATE SCHEMA dbms_u3_q31;
SET search_path TO dbms_u3_q31, public;

CREATE TABLE department (
    department_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_code varchar(10) NOT NULL UNIQUE,
    department_name varchar(100) NOT NULL UNIQUE
);

CREATE TABLE student (
    student_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    roll_number varchar(20) NOT NULL UNIQUE,
    full_name varchar(120) NOT NULL,
    email varchar(254) NOT NULL UNIQUE,
    department_id integer NOT NULL REFERENCES department(department_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    gpa numeric(3, 2) NOT NULL CHECK (gpa BETWEEN 0 AND 10)
);

CREATE TABLE faculty (
    faculty_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(120) NOT NULL,
    email varchar(254) NOT NULL UNIQUE,
    department_id integer NOT NULL REFERENCES department(department_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE course (
    course_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    course_code varchar(15) NOT NULL UNIQUE,
    title varchar(120) NOT NULL,
    department_id integer NOT NULL REFERENCES department(department_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    faculty_id integer NOT NULL REFERENCES faculty(faculty_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    credits smallint NOT NULL CHECK (credits BETWEEN 1 AND 6)
);

CREATE TABLE enrollment (
    student_id integer NOT NULL REFERENCES student(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    course_id integer NOT NULL REFERENCES course(course_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    term varchar(12) NOT NULL,
    grade varchar(2) CHECK (grade IN ('A', 'B', 'C', 'D', 'F')),
    PRIMARY KEY (student_id, course_id, term)
);

ALTER TABLE student
    ADD COLUMN academic_status varchar(12) NOT NULL DEFAULT 'active'
    CHECK (academic_status IN ('active', 'graduated', 'suspended'));
ALTER TABLE course ADD COLUMN catalog_year smallint NOT NULL DEFAULT 2026
    CHECK (catalog_year BETWEEN 2000 AND 2100);

INSERT INTO department (department_code, department_name) VALUES
('CSE', 'Computer Science'),
('ECE', 'Electronics'),
('BIO', 'Biology');

INSERT INTO student (roll_number, full_name, email, department_id, gpa) VALUES
('S1001', 'Aarav Shah', 'aarav@example.edu', 1, 8.20),
('S1002', 'Diya Rao', 'diya@example.edu', 1, 9.10),
('S1003', 'Kabir Das', 'kabir@example.edu', 2, 7.60),
('S1004', 'Mira Sen', 'mira@example.edu', 2, 8.40),
('S1005', 'Neel Iyer', 'neel@example.edu', 3, 7.90),
('S1006', 'Riya Nair', 'riya@example.edu', 1, 8.80),
('S1007', 'Tara Bose', 'tara@example.edu', 3, 9.00),
('S1008', 'Ishaan Roy', 'ishaan@example.edu', 2, 6.90),
('S1009', 'Test Delete', 'delete@example.edu', 3, 5.00);

INSERT INTO faculty (full_name, email, department_id) VALUES
('Dr. A. Mehta', 'amehta@example.edu', 1),
('Dr. K. Sen', 'ksen@example.edu', 2),
('Dr. P. Iyer', 'piyer@example.edu', 3),
('Dr. R. Das', 'rdas@example.edu', 1);

INSERT INTO course (course_code, title, department_id, faculty_id, credits) VALUES
('CS101', 'Database Systems', 1, 1, 4),
('CS102', 'Programming', 1, 4, 3),
('EC201', 'Digital Logic', 2, 2, 4),
('EC202', 'Signals', 2, 2, 3),
('BI101', 'Cell Biology', 3, 3, 3),
('BI102', 'Genetics', 3, 3, 4);

INSERT INTO enrollment (student_id, course_id, term, grade) VALUES
(1, 1, 'Fall-2026', 'A'), (1, 2, 'Fall-2026', 'B'),
(2, 1, 'Fall-2026', 'A'), (2, 2, 'Fall-2026', 'A'),
(3, 3, 'Fall-2026', 'B'), (3, 4, 'Fall-2026', 'A'),
(4, 3, 'Fall-2026', 'A'), (4, 4, 'Fall-2026', 'B'),
(5, 5, 'Fall-2026', 'A'), (5, 6, 'Fall-2026', 'B'),
(6, 1, 'Fall-2026', 'B'), (7, 5, 'Fall-2026', 'A');

UPDATE student SET gpa = 8.35 WHERE roll_number = 'S1001';

-- Safe delete: this test student has no enrollment, so no child row is removed.
DELETE FROM student AS s
WHERE s.roll_number = 'S1009'
  AND NOT EXISTS (SELECT 1 FROM enrollment AS e WHERE e.student_id = s.student_id);

DO $$
BEGIN
    BEGIN
        INSERT INTO enrollment (student_id, course_id, term, grade)
        VALUES (1, 1, 'Invalid-2026', 'Z');
        RAISE EXCEPTION 'Expected the grade CHECK constraint to reject Z';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Rejected invalid grade Z: CHECK constraint enforced.';
    END;
END;
$$;

CREATE TEMP TABLE ddl_drop_demo (id integer);
DROP TABLE ddl_drop_demo;

SELECT department_code, COUNT(*) AS student_count
FROM department AS d
LEFT JOIN student AS s USING (department_id)
GROUP BY department_code
ORDER BY department_code;
SELECT COUNT(*) AS department_count FROM department;
SELECT COUNT(*) AS remaining_student_count FROM student;
SELECT COUNT(*) AS faculty_count FROM faculty;
SELECT COUNT(*) AS course_count FROM course;
SELECT COUNT(*) AS enrollment_count FROM enrollment;
