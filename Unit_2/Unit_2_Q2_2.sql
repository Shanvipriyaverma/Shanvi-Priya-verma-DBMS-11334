-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 2
-- Question Number: 2.2
-- Practical Title: Relational Model, Keys and Integrity Constraints
-- DBMS: PostgreSQL 17
--
-- Candidate keys: student.email; subject.subject_code; exam (subject_id, starts_at);
-- question (exam_id, question_number); response (student_id, exam_id, question_id).
-- The declared primary keys are the selected identifiers. Domain constraints
-- check marks and question numbers; PK/UNIQUE enforce entity integrity; FKs
-- enforce referential integrity. Invalid score and missing-student examples
-- are caught in subtransactions below so the whole script remains runnable.

DROP SCHEMA IF EXISTS dbms_u2_q22 CASCADE;
CREATE SCHEMA dbms_u2_q22;
SET search_path TO dbms_u2_q22, public;

CREATE TABLE student (
    student_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(120) NOT NULL,
    email varchar(254) NOT NULL UNIQUE
);

CREATE TABLE subject (
    subject_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    subject_code varchar(15) NOT NULL UNIQUE,
    title varchar(120) NOT NULL
);

CREATE TABLE exam (
    exam_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    subject_id integer NOT NULL REFERENCES subject(subject_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    starts_at timestamptz NOT NULL,
    total_marks numeric(6, 2) NOT NULL CHECK (total_marks > 0),
    UNIQUE (subject_id, starts_at),
    UNIQUE (exam_id, subject_id)
);

CREATE TABLE question (
    question_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    exam_id integer NOT NULL REFERENCES exam(exam_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    question_number smallint NOT NULL CHECK (question_number > 0),
    prompt text NOT NULL,
    max_marks numeric(6, 2) NOT NULL CHECK (max_marks > 0),
    UNIQUE (exam_id, question_number),
    UNIQUE (exam_id, question_id)
);

CREATE TABLE student_response (
    student_id integer NOT NULL REFERENCES student(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    exam_id integer NOT NULL REFERENCES exam(exam_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    question_id integer NOT NULL,
    answer_text text,
    marks_awarded numeric(6, 2) NOT NULL DEFAULT 0
        CHECK (marks_awarded BETWEEN 0 AND 100),
    PRIMARY KEY (student_id, exam_id, question_id),
    FOREIGN KEY (exam_id, question_id)
        REFERENCES question(exam_id, question_id)
        ON UPDATE CASCADE ON DELETE CASCADE
);

INSERT INTO student (full_name, email) VALUES
('Dev Nair', 'dev@example.edu'),
('Mina Roy', 'mina@example.edu');
INSERT INTO subject (subject_code, title) VALUES ('DB201', 'Database Systems');
INSERT INTO exam (subject_id, starts_at, total_marks) VALUES
(1, TIMESTAMPTZ '2026-12-22 09:00:00+05:30', 100);
INSERT INTO question (exam_id, question_number, prompt, max_marks) VALUES
(1, 1, 'Define a candidate key.', 10);
INSERT INTO student_response (student_id, exam_id, question_id, answer_text, marks_awarded)
VALUES (1, 1, 1, 'A minimal superkey.', 8);

DO $$
BEGIN
    BEGIN
        UPDATE student_response
        SET marks_awarded = 150
        WHERE student_id = 1 AND exam_id = 1 AND question_id = 1;
        RAISE EXCEPTION 'Expected the marks CHECK constraint to reject 150';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Rejected invalid marks: CHECK constraint enforced.';
    END;

    BEGIN
        INSERT INTO student_response (student_id, exam_id, question_id, marks_awarded)
        VALUES (99999, 1, 1, 1);
        RAISE EXCEPTION 'Expected the missing student FK to reject this row';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'Rejected unknown student: foreign key enforced.';
    END;
END;
$$;

SELECT s.full_name, su.subject_code, e.starts_at, q.question_number,
       r.answer_text, r.marks_awarded
FROM student_response AS r
JOIN student AS s USING (student_id)
JOIN exam AS e USING (exam_id)
JOIN subject AS su USING (subject_id)
JOIN question AS q USING (exam_id, question_id);
