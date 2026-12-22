-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 5
-- Question Number: 5.2
-- Practical Title: Automated Audit Trail Using Triggers
-- DBMS: PostgreSQL 17
--
-- The trigger records old/new row values, operation, timestamp and effective
-- database role for stock/price updates and product deletion. Roles are
-- NOLOGIN demonstration roles with least-privilege grants. A security-definer
-- trigger function writes the audit row without granting managers direct
-- permission to alter the audit table.

DROP SCHEMA IF EXISTS dbms_u5_q52 CASCADE;
CREATE SCHEMA dbms_u5_q52;
SET search_path TO dbms_u5_q52, public;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'dbms_admin') THEN
        CREATE ROLE dbms_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'inventory_manager') THEN
        CREATE ROLE inventory_manager NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'readonly_auditor') THEN
        CREATE ROLE readonly_auditor NOLOGIN;
    END IF;
END;
$$;

CREATE TABLE product (
    product_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_name varchar(120) NOT NULL UNIQUE,
    unit_price numeric(10, 2) NOT NULL CHECK (unit_price >= 0),
    stock integer NOT NULL CHECK (stock >= 0)
);

CREATE TABLE product_audit (
    audit_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id integer NOT NULL,
    operation_type char(1) NOT NULL CHECK (operation_type IN ('U', 'D')),
    old_values jsonb NOT NULL,
    new_values jsonb,
    changed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    changed_by name NOT NULL
);

CREATE OR REPLACE FUNCTION record_product_audit()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = dbms_u5_q52, pg_temp
AS $$
DECLARE
    v_actor name := COALESCE(NULLIF(current_setting('role', true), 'none'), session_user)::name;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        INSERT INTO product_audit
            (product_id, operation_type, old_values, new_values, changed_by)
        VALUES
            (OLD.product_id, 'U', to_jsonb(OLD), to_jsonb(NEW), v_actor);
        RETURN NEW;
    END IF;

    INSERT INTO product_audit
        (product_id, operation_type, old_values, new_values, changed_by)
    VALUES
        (OLD.product_id, 'D', to_jsonb(OLD), NULL, v_actor);
    RETURN OLD;
END;
$$;

CREATE TRIGGER product_audit_update
AFTER UPDATE ON product
FOR EACH ROW
WHEN (OLD.unit_price IS DISTINCT FROM NEW.unit_price
   OR OLD.stock IS DISTINCT FROM NEW.stock)
EXECUTE FUNCTION record_product_audit();

CREATE TRIGGER product_audit_delete
BEFORE DELETE ON product
FOR EACH ROW
EXECUTE FUNCTION record_product_audit();

REVOKE ALL ON SCHEMA dbms_u5_q52 FROM PUBLIC;
REVOKE ALL ON product, product_audit FROM PUBLIC, dbms_admin, inventory_manager, readonly_auditor;
REVOKE ALL ON SEQUENCE product_product_id_seq, product_audit_audit_id_seq
    FROM PUBLIC, dbms_admin, inventory_manager, readonly_auditor;
REVOKE ALL ON FUNCTION record_product_audit() FROM PUBLIC;

GRANT USAGE ON SCHEMA dbms_u5_q52 TO dbms_admin, inventory_manager, readonly_auditor;
GRANT ALL ON product, product_audit TO dbms_admin;
GRANT ALL ON SEQUENCE product_product_id_seq, product_audit_audit_id_seq TO dbms_admin;
GRANT SELECT, INSERT, DELETE ON product TO inventory_manager;
GRANT UPDATE (stock, unit_price) ON product TO inventory_manager;
GRANT USAGE, SELECT ON SEQUENCE product_product_id_seq TO inventory_manager;
GRANT SELECT ON product_audit TO readonly_auditor;

INSERT INTO product (product_name, unit_price, stock) VALUES
('Keyboard', 1200.00, 15),
('Mouse', 700.00, 30);

-- Verify permitted/denied access without aborting the script on an expected denial.
DO $$
BEGIN
    IF NOT has_column_privilege('inventory_manager',
                                'dbms_u5_q52.product', 'stock', 'UPDATE') THEN
        RAISE EXCEPTION 'Inventory manager should be able to update stock';
    END IF;
    IF has_column_privilege('inventory_manager',
                            'dbms_u5_q52.product', 'product_name', 'UPDATE') THEN
        RAISE EXCEPTION 'Inventory manager must not update product names';
    END IF;
    IF has_table_privilege('readonly_auditor',
                           'dbms_u5_q52.product', 'UPDATE') THEN
        RAISE EXCEPTION 'Readonly auditor must not update products';
    END IF;
    IF NOT has_table_privilege('readonly_auditor',
                               'dbms_u5_q52.product_audit', 'SELECT') THEN
        RAISE EXCEPTION 'Readonly auditor should be able to read audit records';
    END IF;
    RAISE NOTICE 'Permissions verified: stock update allowed; name update and auditor update denied.';
END;
$$;

SET ROLE inventory_manager;
UPDATE product SET stock = stock - 2, unit_price = 1250.00 WHERE product_name = 'Keyboard';
DELETE FROM product WHERE product_name = 'Mouse';
RESET ROLE;

SELECT audit_id, product_id, operation_type, old_values, new_values,
       changed_at, changed_by
FROM product_audit
ORDER BY audit_id;
