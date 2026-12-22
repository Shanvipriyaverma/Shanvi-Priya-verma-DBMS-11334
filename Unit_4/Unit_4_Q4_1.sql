-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 4
-- Question Number: 4.1
-- Practical Title: Functional Dependency and Candidate-Key Analyzer
-- DBMS: PostgreSQL 17
--
-- UNIVERSITY_RECORD(Student_ID, Student_Name, Dept_ID, Dept_Name, Course_ID,
-- Course_Name, Faculty_ID, Faculty_Name, Grade)
-- Realistic FDs:
-- Student_ID -> Student_Name, Dept_ID
-- Dept_ID -> Dept_Name
-- Course_ID -> Course_Name, Faculty_ID
-- Faculty_ID -> Faculty_Name
-- (Student_ID, Course_ID) -> Grade
-- Thus (Student_ID, Course_ID) is the candidate key: its closure contains every
-- attribute, while neither single-attribute subset does. Partial dependencies
-- (Student_ID -> Student_Name; Course_ID -> Course_Name) and transitive
-- dependencies (Student_ID -> Dept_ID -> Dept_Name and Course_ID -> Faculty_ID
-- -> Faculty_Name) cause redundancy. The selected primary key is the composite
-- candidate key. A superkey is any superset of a candidate key.

DROP SCHEMA IF EXISTS dbms_u4_q41 CASCADE;
CREATE SCHEMA dbms_u4_q41;
SET search_path TO dbms_u4_q41, public;

CREATE TABLE functional_dependency (
    fd_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    lhs text[] NOT NULL,
    rhs text[] NOT NULL
);

INSERT INTO functional_dependency (lhs, rhs) VALUES
(ARRAY['student_id'], ARRAY['student_name', 'department_id']),
(ARRAY['department_id'], ARRAY['department_name']),
(ARRAY['course_id'], ARRAY['course_name', 'faculty_id']),
(ARRAY['faculty_id'], ARRAY['faculty_name']),
(ARRAY['student_id', 'course_id'], ARRAY['grade']);

-- Attribute closure calculated iteratively from the FD rows.
WITH RECURSIVE closure(attributes) AS (
    SELECT ARRAY['student_id', 'course_id']::text[]
    UNION
    SELECT ARRAY(
        SELECT DISTINCT attribute
        FROM unnest(c.attributes || fd.rhs) AS u(attribute)
        ORDER BY attribute
    )::text[]
    FROM closure AS c
    JOIN functional_dependency AS fd ON fd.lhs <@ c.attributes
    WHERE NOT fd.rhs <@ c.attributes
)
SELECT attributes AS closure_of_student_id_and_course_id
FROM closure
ORDER BY cardinality(attributes) DESC
LIMIT 1;

-- Single-attribute subset closures show why neither Student_ID nor Course_ID
-- is a key; applying the same FD rules yields only its dependent attributes.
WITH RECURSIVE student_closure(attributes) AS (
    SELECT ARRAY['student_id']::text[]
    UNION
    SELECT ARRAY(
        SELECT DISTINCT attribute
        FROM unnest(c.attributes || fd.rhs) AS u(attribute)
        ORDER BY attribute
    )::text[]
    FROM student_closure AS c
    JOIN functional_dependency AS fd ON fd.lhs <@ c.attributes
    WHERE NOT fd.rhs <@ c.attributes
)
SELECT attributes AS closure_of_student_id
FROM student_closure
ORDER BY cardinality(attributes) DESC
LIMIT 1;

WITH RECURSIVE course_closure(attributes) AS (
    SELECT ARRAY['course_id']::text[]
    UNION
    SELECT ARRAY(
        SELECT DISTINCT attribute
        FROM unnest(c.attributes || fd.rhs) AS u(attribute)
        ORDER BY attribute
    )::text[]
    FROM course_closure AS c
    JOIN functional_dependency AS fd ON fd.lhs <@ c.attributes
    WHERE NOT fd.rhs <@ c.attributes
)
SELECT attributes AS closure_of_course_id
FROM course_closure
ORDER BY cardinality(attributes) DESC
LIMIT 1;

-- Sample rows illustrate that a student may take multiple courses.
CREATE TABLE university_record (
    student_id integer NOT NULL,
    student_name varchar(100) NOT NULL,
    department_id integer NOT NULL,
    department_name varchar(100) NOT NULL,
    course_id integer NOT NULL,
    course_name varchar(100) NOT NULL,
    faculty_id integer NOT NULL,
    faculty_name varchar(100) NOT NULL,
    grade varchar(2) NOT NULL,
    PRIMARY KEY (student_id, course_id)
);

INSERT INTO university_record VALUES
(101, 'Aarav Shah', 10, 'Computer Science', 501, 'Databases', 901, 'Dr. Rao', 'A'),
(101, 'Aarav Shah', 10, 'Computer Science', 502, 'Algorithms', 902, 'Dr. Sen', 'B'),
(102, 'Mira Patel', 20, 'Biology', 501, 'Databases', 901, 'Dr. Rao', 'A');

SELECT * FROM university_record ORDER BY student_id, course_id;
