-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 4
-- Question Number: 4.2
-- Practical Title: Normalization Case Study: 1NF to BCNF
-- DBMS: PostgreSQL 17
--
-- The 1NF order-line relation has one product per row:
-- Order_ID -> Order_Date, Customer_ID
-- Customer_ID -> Customer_Name, Customer_City
-- Product_ID -> Product_Name, Unit_Price
-- (Order_ID, Product_ID) -> Quantity
-- Candidate key: (Order_ID, Product_ID). Repeating customer/order/product
-- details create update, insertion and deletion anomalies. 2NF removes
-- attributes dependent on only part of the composite key; 3NF then removes
-- Customer_ID -> Customer_Name/City. The final relations are Customer,
-- Product, Orders and Order_Item. Each determinant is a key in its relation,
-- so the decomposition is also in BCNF. Joins on the declared keys are
-- lossless; every listed FD remains enforceable in a single relation.
-- Product_ID -> Unit_Price is assumed by the assignment. A production system
-- that must preserve historical prices can additionally store sale-time price
-- on Order_Item.

DROP SCHEMA IF EXISTS dbms_u4_q42 CASCADE;
CREATE SCHEMA dbms_u4_q42;
SET search_path TO dbms_u4_q42, public;

CREATE TABLE order_line_1nf (
    order_id integer NOT NULL,
    order_date date NOT NULL,
    customer_id integer NOT NULL,
    customer_name varchar(120) NOT NULL,
    customer_city varchar(80) NOT NULL,
    product_id integer NOT NULL,
    product_name varchar(120) NOT NULL,
    unit_price numeric(10, 2) NOT NULL CHECK (unit_price >= 0),
    quantity integer NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO order_line_1nf VALUES
(7001, DATE '2026-10-10', 41, 'Anaya Shah', 'Pune', 301, 'Keyboard', 1200, 1),
(7001, DATE '2026-10-10', 41, 'Anaya Shah', 'Pune', 302, 'Mouse', 700, 2),
(7002, DATE '2026-10-11', 42, 'Dev Nair', 'Mumbai', 301, 'Keyboard', 1200, 1);

-- 1NF: atomic values and one product per order-line row.
-- 2NF: split product/order attributes that depend on part of the composite key.
CREATE TABLE order_header_2nf (
    order_id integer PRIMARY KEY,
    order_date date NOT NULL,
    customer_id integer NOT NULL,
    customer_name varchar(120) NOT NULL,
    customer_city varchar(80) NOT NULL
);

CREATE TABLE product_2nf (
    product_id integer PRIMARY KEY,
    product_name varchar(120) NOT NULL,
    unit_price numeric(10, 2) NOT NULL CHECK (unit_price >= 0)
);

CREATE TABLE order_item_2nf (
    order_id integer NOT NULL REFERENCES order_header_2nf(order_id),
    product_id integer NOT NULL REFERENCES product_2nf(product_id),
    quantity integer NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO order_header_2nf
SELECT DISTINCT order_id, order_date, customer_id, customer_name, customer_city
FROM order_line_1nf;
INSERT INTO product_2nf
SELECT DISTINCT product_id, product_name, unit_price FROM order_line_1nf;
INSERT INTO order_item_2nf
SELECT order_id, product_id, quantity FROM order_line_1nf;

SELECT * FROM order_header_2nf ORDER BY order_id;
SELECT * FROM product_2nf ORDER BY product_id;
SELECT * FROM order_item_2nf ORDER BY order_id, product_id;

-- 3NF: remove the transitive customer dependency from the order header.
CREATE TABLE customer (
    customer_id integer PRIMARY KEY,
    customer_name varchar(120) NOT NULL,
    customer_city varchar(80) NOT NULL
);

CREATE TABLE product (
    product_id integer PRIMARY KEY,
    product_name varchar(120) NOT NULL,
    unit_price numeric(10, 2) NOT NULL CHECK (unit_price >= 0)
);

CREATE TABLE orders (
    order_id integer PRIMARY KEY,
    order_date date NOT NULL,
    customer_id integer NOT NULL REFERENCES customer(customer_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE order_item (
    order_id integer NOT NULL REFERENCES orders(order_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    product_id integer NOT NULL REFERENCES product(product_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    quantity integer NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO customer
SELECT DISTINCT customer_id, customer_name, customer_city
FROM order_header_2nf;
INSERT INTO product
SELECT product_id, product_name, unit_price FROM product_2nf;
INSERT INTO orders
SELECT order_id, order_date, customer_id FROM order_header_2nf;
INSERT INTO order_item
SELECT order_id, product_id, quantity FROM order_item_2nf;

-- Reconstruct the original 1NF facts by a lossless join on primary/foreign keys.
SELECT o.order_id, o.order_date, c.customer_id, c.customer_name, c.customer_city,
       p.product_id, p.product_name, p.unit_price, oi.quantity
FROM orders AS o
JOIN customer AS c USING (customer_id)
JOIN order_item AS oi USING (order_id)
JOIN product AS p USING (product_id)
ORDER BY o.order_id, p.product_id;
