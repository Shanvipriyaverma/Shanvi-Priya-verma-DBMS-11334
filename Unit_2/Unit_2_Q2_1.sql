-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 2
-- Question Number: 2.1
-- Practical Title: ER Model for a Campus Placement System
-- DBMS: PostgreSQL 17
--
-- ER relationships/cardinalities:
-- Department 1:N Student; Student M:N Job resolved by Application;
-- Company 1:N Job; Job 1:N Interview and Application 1:N Interview.
-- [Department] 1 ----< N [Student] 1 ----< N [Application] N >---- 1 [Job]
--                                                        [Job] N >---- 1 [Company]
-- [Student] 1 ----< N [Student_Skill]    [Application] 1 ----< N [Interview]
-- Every FK is mandatory (total child participation); a student/job can exist
-- before any applications/interviews (optional parent participation).
-- Student full name is composite in the ER view (first_name, last_name).
-- Skills are multivalued and are represented by Student_Skill rows.
-- Age is derived from date_of_birth in v_student_placement_profile.
-- The associative Application has the Student/Job pair as its natural key.

DROP SCHEMA IF EXISTS dbms_u2_q21 CASCADE;
CREATE SCHEMA dbms_u2_q21;
SET search_path TO dbms_u2_q21, public;

CREATE TABLE department (
    department_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_name varchar(100) NOT NULL UNIQUE
);

CREATE TABLE student (
    student_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_id integer NOT NULL REFERENCES department(department_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    first_name varchar(60) NOT NULL,
    last_name varchar(60) NOT NULL,
    email varchar(254) NOT NULL UNIQUE,
    date_of_birth date NOT NULL,
    graduation_year smallint NOT NULL CHECK (graduation_year BETWEEN 2000 AND 2100)
);

CREATE TABLE student_skill (
    student_id integer NOT NULL REFERENCES student(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    skill_name varchar(60) NOT NULL,
    proficiency varchar(12) NOT NULL
        CHECK (proficiency IN ('beginner', 'intermediate', 'advanced')),
    PRIMARY KEY (student_id, skill_name)
);

CREATE TABLE company (
    company_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company_name varchar(120) NOT NULL UNIQUE,
    industry varchar(80) NOT NULL,
    website varchar(254)
);

CREATE TABLE job (
    job_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company_id integer NOT NULL REFERENCES company(company_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    job_title varchar(100) NOT NULL,
    location varchar(100) NOT NULL,
    minimum_cgpa numeric(3, 2) NOT NULL CHECK (minimum_cgpa BETWEEN 0 AND 10),
    openings integer NOT NULL CHECK (openings > 0),
    posted_on date NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE application (
    student_id integer NOT NULL REFERENCES student(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    job_id integer NOT NULL REFERENCES job(job_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    applied_on date NOT NULL DEFAULT CURRENT_DATE,
    status varchar(12) NOT NULL DEFAULT 'submitted'
        CHECK (status IN ('submitted', 'shortlisted', 'rejected', 'offered', 'withdrawn')),
    resume_url varchar(500),
    PRIMARY KEY (student_id, job_id)
);

CREATE TABLE interview (
    interview_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id integer NOT NULL,
    job_id integer NOT NULL,
    round_number smallint NOT NULL CHECK (round_number > 0),
    scheduled_at timestamptz NOT NULL,
    outcome varchar(12) CHECK (outcome IN ('pending', 'passed', 'failed')),
    interviewer_name varchar(120),
    FOREIGN KEY (student_id, job_id)
        REFERENCES application(student_id, job_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    UNIQUE (student_id, job_id, round_number)
);

CREATE VIEW v_student_placement_profile AS
SELECT s.student_id, s.first_name, s.last_name, d.department_name,
       s.graduation_year,
       EXTRACT(YEAR FROM AGE(CURRENT_DATE, s.date_of_birth))::integer AS age_years
FROM student AS s
JOIN department AS d USING (department_id);

INSERT INTO department (department_name) VALUES ('Computer Science');
INSERT INTO student
    (department_id, first_name, last_name, email, date_of_birth, graduation_year)
VALUES (1, 'Ira', 'Mehta', 'ira@example.edu', DATE '2004-05-20', 2027);
INSERT INTO student_skill (student_id, skill_name, proficiency) VALUES
(1, 'SQL', 'intermediate'), (1, 'Python', 'advanced');
INSERT INTO company (company_name, industry, website) VALUES
('Northstar Analytics', 'Technology', 'https://example.test');
INSERT INTO job (company_id, job_title, location, minimum_cgpa, openings) VALUES
(1, 'Data Analyst', 'Pune', 7.00, 3);
INSERT INTO application (student_id, job_id, status) VALUES (1, 1, 'shortlisted');
INSERT INTO interview
    (student_id, job_id, round_number, scheduled_at, outcome, interviewer_name)
VALUES (1, 1, 1, TIMESTAMPTZ '2026-12-28 14:00:00+05:30', 'pending', 'R. Kumar');

SELECT * FROM v_student_placement_profile;
SELECT s.first_name, s.last_name, ss.skill_name, ss.proficiency
FROM student AS s JOIN student_skill AS ss USING (student_id)
ORDER BY ss.skill_name;
SELECT c.company_name, j.job_title, a.status, i.round_number, i.outcome
FROM application AS a
JOIN student AS s USING (student_id)
JOIN job AS j USING (job_id)
JOIN company AS c USING (company_id)
LEFT JOIN interview AS i USING (student_id, job_id);
