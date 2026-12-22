-- Name: Shanvi Priya Verma
-- Roll Number: 11334
-- Unit Number: 3
-- Question Number: 3.2
-- Practical Title: Retail Analytics Using Joins, Subqueries and Aggregates
-- DBMS: PostgreSQL 17
--
-- Query outputs below cover customer totals, never-ordered products, the
-- highest-value order, monthly revenue, category sales and above-average
-- spenders. LEFT JOIN, INNER JOIN, GROUP BY, HAVING, aggregates and subqueries
-- are included.

DROP SCHEMA IF EXISTS dbms_u3_q32 CASCADE;
CREATE SCHEMA dbms_u3_q32;
SET search_path TO dbms_u3_q32, public;

CREATE TABLE customer (
    customer_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(120) NOT NULL,
    email varchar(254) NOT NULL UNIQUE,
    city varchar(80) NOT NULL
);

CREATE TABLE product (
    product_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_name varchar(120) NOT NULL UNIQUE,
    category varchar(80) NOT NULL,
    unit_price numeric(10, 2) NOT NULL CHECK (unit_price >= 0)
);

CREATE TABLE orders (
    order_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES customer(customer_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    order_date date NOT NULL,
    status varchar(12) NOT NULL CHECK (status IN ('placed', 'paid', 'shipped', 'cancelled'))
);

CREATE TABLE order_item (
    order_id integer NOT NULL REFERENCES orders(order_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    product_id integer NOT NULL REFERENCES product(product_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    quantity integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(10, 2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO customer (full_name, email, city) VALUES
('Anaya Shah', 'anaya@example.test', 'Pune'),
('Dev Nair', 'dev@example.test', 'Mumbai'),
('Ira Mehta', 'ira@example.test', 'Pune'),
('Kian Das', 'kian@example.test', 'Delhi'),
('Mira Roy', 'mira@example.test', 'Chennai');

INSERT INTO product (product_name, category, unit_price) VALUES
('Keyboard', 'Accessories', 1200.00),
('Mouse', 'Accessories', 700.00),
('Monitor', 'Electronics', 12500.00),
('Notebook', 'Stationery', 80.00),
('Webcam', 'Electronics', 3200.00);

INSERT INTO orders (customer_id, order_date, status) VALUES
(1, DATE '2026-01-05', 'paid'),
(1, DATE '2026-02-10', 'shipped'),
(2, DATE '2026-01-20', 'paid'),
(3, DATE '2026-02-18', 'placed'),
(4, DATE '2026-02-20', 'paid');

INSERT INTO order_item (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 1200.00), (1, 3, 1, 12500.00),
(2, 2, 2, 700.00), (2, 4, 5, 80.00),
(3, 3, 2, 12500.00), (3, 1, 1, 1200.00),
(4, 4, 10, 80.00), (5, 2, 1, 700.00);

-- 1. Customer-wise totals, including customers with no orders.
SELECT c.customer_id, c.full_name,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(12, 2) AS order_total
FROM customer AS c
LEFT JOIN orders AS o USING (customer_id)
LEFT JOIN order_item AS oi USING (order_id)
GROUP BY c.customer_id, c.full_name
ORDER BY c.customer_id;

-- 2. Products never ordered (non-correlated NOT EXISTS subquery).
SELECT p.product_id, p.product_name
FROM product AS p
WHERE NOT EXISTS (
    SELECT 1 FROM order_item AS oi WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;

-- 3. Highest-value order.
SELECT o.order_id, c.full_name,
       SUM(oi.quantity * oi.unit_price)::numeric(12, 2) AS order_total
FROM orders AS o
JOIN customer AS c USING (customer_id)
JOIN order_item AS oi USING (order_id)
GROUP BY o.order_id, c.full_name
ORDER BY order_total DESC, o.order_id
LIMIT 1;

-- 4. Monthly revenue from paid/shipped orders.
SELECT date_trunc('month', o.order_date)::date AS revenue_month,
       SUM(oi.quantity * oi.unit_price)::numeric(12, 2) AS revenue
FROM orders AS o
JOIN order_item AS oi USING (order_id)
WHERE o.status IN ('paid', 'shipped')
GROUP BY date_trunc('month', o.order_date)
ORDER BY revenue_month;

-- 5. Category-wise sales; HAVING filters categories with sales above $1,000.
SELECT p.category, SUM(oi.quantity * oi.unit_price)::numeric(12, 2) AS sales
FROM product AS p
JOIN order_item AS oi USING (product_id)
GROUP BY p.category
HAVING SUM(oi.quantity * oi.unit_price) > 1000
ORDER BY sales DESC;

-- 6. Customers whose lifetime spending is above the average customer spend.
WITH customer_spend AS (
    SELECT c.customer_id, c.full_name,
           COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS spend
    FROM customer AS c
    LEFT JOIN orders AS o USING (customer_id)
    LEFT JOIN order_item AS oi USING (order_id)
    GROUP BY c.customer_id, c.full_name
)
SELECT customer_id, full_name, spend::numeric(12, 2)
FROM customer_spend
WHERE spend > (SELECT AVG(spend) FROM customer_spend)
ORDER BY spend DESC;
