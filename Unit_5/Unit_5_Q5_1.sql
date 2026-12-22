-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 5
-- Question Number: 5.1
-- Practical Title: PL/pgSQL Stored Procedure and Function Toolkit
-- DBMS: PostgreSQL 17
--
-- The net-pay function validates inputs and raises an exception on invalid
-- amounts. The monthly procedure iterates department employees using a
-- cursor-based FOR query, applies IF/ELSE deduction logic and upserts one
-- salary transaction per employee/month. Invalid input is tested safely.

DROP SCHEMA IF EXISTS dbms_u5_q51 CASCADE;
CREATE SCHEMA dbms_u5_q51;
SET search_path TO dbms_u5_q51, public;

CREATE TABLE employee (
    employee_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(120) NOT NULL,
    department_id integer NOT NULL,
    basic_pay numeric(12, 2) NOT NULL CHECK (basic_pay >= 0),
    active boolean NOT NULL DEFAULT true
);

CREATE TABLE salary_transaction (
    salary_transaction_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id integer NOT NULL REFERENCES employee(employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    pay_month date NOT NULL CHECK (EXTRACT(DAY FROM pay_month) = 1),
    basic_pay numeric(12, 2) NOT NULL CHECK (basic_pay >= 0),
    allowances numeric(12, 2) NOT NULL CHECK (allowances >= 0),
    deductions numeric(12, 2) NOT NULL CHECK (deductions >= 0),
    net_pay numeric(12, 2) NOT NULL CHECK (net_pay >= 0),
    processed_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (employee_id, pay_month)
);

CREATE OR REPLACE FUNCTION calculate_net_salary(
    p_basic_pay numeric,
    p_allowances numeric,
    p_deductions numeric
)
RETURNS numeric
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
    IF p_basic_pay IS NULL OR p_allowances IS NULL OR p_deductions IS NULL THEN
        RAISE EXCEPTION 'Salary inputs cannot be NULL';
    END IF;
    IF p_basic_pay < 0 OR p_allowances < 0 OR p_deductions < 0 THEN
        RAISE EXCEPTION 'Salary inputs cannot be negative';
    END IF;
    IF p_basic_pay + p_allowances < p_deductions THEN
        RAISE EXCEPTION 'Deductions cannot exceed gross pay';
    END IF;
    RETURN ROUND(p_basic_pay + p_allowances - p_deductions, 2);
END;
$$;

CREATE OR REPLACE PROCEDURE process_monthly_payroll(
    p_department_id integer,
    p_pay_month date
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_employee employee%ROWTYPE;
    v_allowances numeric(12, 2);
    v_deductions numeric(12, 2);
BEGIN
    IF p_department_id IS NULL OR p_pay_month IS NULL THEN
        RAISE EXCEPTION 'Department and pay month are required';
    END IF;
    IF date_trunc('month', p_pay_month)::date <> p_pay_month THEN
        RAISE EXCEPTION 'Pay month must be the first day of a month';
    END IF;

    FOR v_employee IN
        SELECT * FROM employee
        WHERE department_id = p_department_id AND active
        ORDER BY employee_id
    LOOP
        IF v_employee.basic_pay >= 50000 THEN
            v_allowances := ROUND(v_employee.basic_pay * 0.20, 2);
        ELSE
            v_allowances := ROUND(v_employee.basic_pay * 0.10, 2);
        END IF;
        v_deductions := ROUND(v_employee.basic_pay * 0.10, 2);

        INSERT INTO salary_transaction
            (employee_id, pay_month, basic_pay, allowances, deductions, net_pay)
        VALUES
            (v_employee.employee_id, p_pay_month, v_employee.basic_pay,
             v_allowances, v_deductions,
             calculate_net_salary(v_employee.basic_pay, v_allowances, v_deductions))
        ON CONFLICT (employee_id, pay_month) DO UPDATE
        SET basic_pay = EXCLUDED.basic_pay,
            allowances = EXCLUDED.allowances,
            deductions = EXCLUDED.deductions,
            net_pay = EXCLUDED.net_pay,
            processed_at = CURRENT_TIMESTAMP;
    END LOOP;
END;
$$;

INSERT INTO employee (full_name, department_id, basic_pay) VALUES
('Asha Rao', 10, 60000),
('Karan Shah', 10, 40000),
('Leena Das', 20, 52000);

SELECT calculate_net_salary(60000, 12000, 6000) AS example_net_salary;
CALL process_monthly_payroll(10, DATE '2026-12-01');

DO $$
DECLARE
    v_rejected boolean;
BEGIN
    v_rejected := false;
    BEGIN
        PERFORM calculate_net_salary(1000, 0, 1500);
    EXCEPTION
        WHEN raise_exception THEN
            v_rejected := true;
    END;
    IF NOT v_rejected THEN
        RAISE EXCEPTION 'Expected deductions validation to fail';
    END IF;
    RAISE NOTICE 'Rejected invalid salary input as expected.';

    v_rejected := false;
    BEGIN
        CALL process_monthly_payroll(10, DATE '2026-12-15');
    EXCEPTION
        WHEN raise_exception THEN
            v_rejected := true;
    END;
    IF NOT v_rejected THEN
        RAISE EXCEPTION 'Expected first-of-month validation to fail';
    END IF;
    RAISE NOTICE 'Rejected invalid payroll date as expected.';
END;
$$;

SELECT e.full_name, st.pay_month, st.basic_pay, st.allowances,
       st.deductions, st.net_pay
FROM salary_transaction AS st
JOIN employee AS e USING (employee_id)
ORDER BY e.employee_id;
