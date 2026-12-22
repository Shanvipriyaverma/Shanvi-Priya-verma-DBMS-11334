-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 1
-- Question Number: 1.1
-- Practical Title: University Database Blueprint
-- DBMS: PostgreSQL 17
--
-- Three-schema architecture:
-- +----------------------------------------------------------+
-- | EXTERNAL: student / faculty / examination-cell views     |
-- +----------------------------+-----------------------------+
--                              | mappings
-- +----------------------------v-----------------------------+
-- | CONCEPTUAL: Department, Student, Course, Enrollment      |
-- +----------------------------+-----------------------------+
--                              | storage mappings
-- +----------------------------v-----------------------------+
-- | INTERNAL: heap pages, B-tree indexes, constraints        |
-- +----------------------------------------------------------+
-- The student view's session setting illustrates personalization; a production
-- deployment must bind it to authenticated identity/RLS rather than trust input.
--
-- Users and their responsibilities/data:
-- DBA: accounts, backup/recovery, access control and performance; all metadata.
-- Faculty: assigned courses, enrolled students and class rosters.
-- Student: own courses, enrollment status and grades.
-- Examination cell: verified enrollment and official course grades.
--
-- Logical independence example: adding Student.preferred_name or splitting an
-- address into its own relation need not change existing external views.
-- Physical independence example: changing heap layout or adding/rebuilding an
-- index affects storage/access paths, not the relations or application queries.

DROP SCHEMA IF EXISTS dbms_u1_q11 CASCADE;
CREATE SCHEMA dbms_u1_q11;
SET search_path TO dbms_u1_q11, public;

CREATE TABLE department (
    department_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_code varchar(10) NOT NULL UNIQUE,
    department_name varchar(100) NOT NULL UNIQUE,
    office_location varchar(100)
);

CREATE TABLE student (
    student_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    admission_number varchar(20) NOT NULL UNIQUE,
    full_name varchar(120) NOT NULL,
    email varchar(254) NOT NULL UNIQUE,
    date_of_birth date,
    department_id integer NOT NULL REFERENCES department(department_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    admitted_on date NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE course (
    course_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    course_code varchar(15) NOT NULL UNIQUE,
    title varchar(120) NOT NULL,
    credits smallint NOT NULL CHECK (credits BETWEEN 1 AND 6),
    department_id integer NOT NULL REFERENCES department(department_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE enrollment (
    student_id integer NOT NULL REFERENCES student(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    course_id integer NOT NULL REFERENCES course(course_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    term varchar(12) NOT NULL,
    academic_year smallint NOT NULL CHECK (academic_year BETWEEN 2000 AND 2100),
    grade varchar(2) CHECK (grade IN ('A', 'B', 'C', 'D', 'F')),
    enrolled_on date NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (student_id, course_id, term, academic_year)
);

CREATE INDEX enrollment_course_idx ON enrollment(course_id);

CREATE VIEW student_academic_records AS
SELECT s.student_id, s.full_name, c.course_code, c.title, e.term,
       e.academic_year, e.grade
FROM student AS s
JOIN enrollment AS e USING (student_id)
JOIN course AS c USING (course_id)
WHERE s.student_id =
      NULLIF(current_setting('app.student_id', true), '')::integer;

CREATE VIEW faculty_course_roster AS
SELECT c.course_code, c.title, e.term, e.academic_year,
       s.student_id, s.full_name
FROM enrollment AS e
JOIN student AS s USING (student_id)
JOIN course AS c USING (course_id);

CREATE VIEW exam_cell_results AS
SELECT s.admission_number, s.full_name, d.department_name,
       c.course_code, c.title, e.term, e.academic_year, e.grade
FROM enrollment AS e
JOIN student AS s USING (student_id)
JOIN department AS d USING (department_id)
JOIN course AS c USING (course_id);

INSERT INTO department (department_code, department_name, office_location) VALUES
('CSE', 'Computer Science', 'Block A'),
('BIO', 'Biological Sciences', 'Block B');

INSERT INTO student (admission_number, full_name, email, date_of_birth, department_id) VALUES
('U1001', 'Aarav Shah', 'aarav@example.edu', DATE '2005-04-12', 1),
('U1002', 'Mira Patel', 'mira@example.edu', DATE '2004-11-03', 1);

INSERT INTO course (course_code, title, credits, department_id) VALUES
('CS101', 'Database Fundamentals', 4, 1),
('BIO110', 'Cell Biology', 3, 2);

INSERT INTO enrollment (student_id, course_id, term, academic_year, grade) VALUES
(1, 1, 'Fall', 2026, 'A'),
(2, 1, 'Fall', 2026, 'B'),
(2, 2, 'Fall', 2026, NULL);

-- Student external view: set the authenticated student's identifier first.
SELECT set_config('app.student_id', '1', false);
SELECT * FROM student_academic_records ORDER BY course_code;

-- Faculty roster and examination-cell external views.
SELECT * FROM faculty_course_roster ORDER BY course_code, student_id;
SELECT * FROM exam_cell_results ORDER BY admission_number, course_code;
