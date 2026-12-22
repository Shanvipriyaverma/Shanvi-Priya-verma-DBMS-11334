-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 1
-- Question Number: 1.2
-- Practical Title: Relational Database Design for a Clinic
-- DBMS: PostgreSQL 17
--
-- Data dictionary (types are also visible through information_schema below):
-- patient: patient_id PK, full_name, date_of_birth, phone, email.
-- doctor: doctor_id PK, full_name, specialty, license_number (unique).
-- appointment: appointment_id PK, patient_id and doctor_id FKs,
--   starts_at, status and notes; one doctor cannot have two appointments
--   at the same time.
-- prescription: prescription_id PK, appointment_id FK, issued_on, notes.
-- prescription_item: prescription_id + line_number PK, medicine, dosage,
--   duration_days and instructions.
-- billing: bill_id PK, appointment_id FK (one bill per appointment),
--   amount, status and issued_on.
--
-- Schema is the relatively stable table/column/key/constraint definition.
-- Instance is the current rows, e.g. patient 1 and appointment 1 inserted below.
-- A DBMS reduces duplicate patient details, enforces constraints, serializes
-- concurrent transactions and supports logged backup/recovery.

DROP SCHEMA IF EXISTS dbms_u1_q12 CASCADE;
CREATE SCHEMA dbms_u1_q12;
SET search_path TO dbms_u1_q12, public;

CREATE TABLE patient (
    patient_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(120) NOT NULL,
    date_of_birth date NOT NULL,
    phone varchar(20) NOT NULL UNIQUE,
    email varchar(254) UNIQUE,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE doctor (
    doctor_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(120) NOT NULL,
    specialty varchar(80) NOT NULL,
    license_number varchar(30) NOT NULL UNIQUE,
    phone varchar(20) UNIQUE
);

CREATE TABLE appointment (
    appointment_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    patient_id integer NOT NULL REFERENCES patient(patient_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    doctor_id integer NOT NULL REFERENCES doctor(doctor_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    starts_at timestamptz NOT NULL,
    status varchar(12) NOT NULL DEFAULT 'scheduled'
        CHECK (status IN ('scheduled', 'completed', 'cancelled')),
    notes text,
    UNIQUE (doctor_id, starts_at)
);

CREATE TABLE prescription (
    prescription_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appointment_id integer NOT NULL UNIQUE REFERENCES appointment(appointment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    issued_on date NOT NULL DEFAULT CURRENT_DATE,
    notes text
);

CREATE TABLE prescription_item (
    prescription_id integer NOT NULL REFERENCES prescription(prescription_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    line_number smallint NOT NULL CHECK (line_number > 0),
    medicine_name varchar(120) NOT NULL,
    dosage varchar(80) NOT NULL,
    duration_days smallint NOT NULL CHECK (duration_days > 0),
    instructions text,
    PRIMARY KEY (prescription_id, line_number)
);

CREATE TABLE billing (
    bill_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appointment_id integer NOT NULL UNIQUE REFERENCES appointment(appointment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    amount numeric(10, 2) NOT NULL CHECK (amount >= 0),
    status varchar(10) NOT NULL DEFAULT 'unpaid'
        CHECK (status IN ('unpaid', 'paid', 'waived')),
    issued_on date NOT NULL DEFAULT CURRENT_DATE,
    paid_at timestamptz
);

CREATE INDEX appointment_patient_time_idx ON appointment(patient_id, starts_at);

INSERT INTO patient (full_name, date_of_birth, phone, email) VALUES
('Anika Rao', DATE '1992-06-18', '+91-9000000001', 'anika@example.test');
INSERT INTO doctor (full_name, specialty, license_number, phone) VALUES
('Dr. Kabir Sen', 'General Medicine', 'MED-2048', '+91-9000000010');
INSERT INTO appointment (patient_id, doctor_id, starts_at, status, notes) VALUES
(1, 1, TIMESTAMPTZ '2026-12-23 10:30:00+05:30', 'scheduled', 'Initial consultation');
INSERT INTO prescription (appointment_id, notes) VALUES (1, 'Take after meals');
INSERT INTO prescription_item
    (prescription_id, line_number, medicine_name, dosage, duration_days, instructions)
VALUES (1, 1, 'Example medicine', '250 mg twice daily', 5, 'After meals');
INSERT INTO billing (appointment_id, amount, status) VALUES (1, 650.00, 'unpaid');

-- Inspect the data dictionary for this practical's schema.
SELECT table_name, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'dbms_u1_q12'
ORDER BY table_name, ordinal_position;

-- Instance samples: current patient, appointment, prescription and bill rows.
SELECT p.patient_id, p.full_name, a.starts_at, a.status,
       pr.prescription_id, b.amount, b.status AS bill_status
FROM patient AS p
JOIN appointment AS a USING (patient_id)
LEFT JOIN prescription AS pr USING (appointment_id)
JOIN billing AS b USING (appointment_id);
