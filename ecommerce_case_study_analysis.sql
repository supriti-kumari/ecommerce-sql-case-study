-- ============================================================================
-- E-COMMERCE COMPANY CASE STUDY
-- Database: ecommerce_case_study
-- Domain: E-Commerce Retail Analytics (Customers, Products, Orders, OrderDetails)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- PHASE 1: Database and Table Setup
-- ----------------------------------------------------------------------------

CREATE DATABASE IF NOT EXISTS ecommerce_case_study;
USE ecommerce_case_study;

CREATE TABLE IF NOT EXISTS customers (
    customer_id INT,
    name VARCHAR(100),
    location VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS products (
    product_id INT,
    name VARCHAR(100),
    category VARCHAR(100),
    price INT
);

CREATE TABLE IF NOT EXISTS orders (
    order_id INT,
    order_date DATE,
    customer_id INT,
    total_amount INT
);

CREATE TABLE IF NOT EXISTS orderdetails (
    order_id INT,
    product_id INT,
    quantity INT,
    price_per_unit INT
);

SHOW TABLES;


-- ----------------------------------------------------------------------------
-- PHASE 2: Dataset Import and Verification
-- Expected row counts: customers = 100, products = 8, orders = 200, orderdetails = 519
-- ----------------------------------------------------------------------------

SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'products' AS table_name, COUNT(*) AS row_count FROM products
UNION ALL
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL
SELECT 'orderdetails' AS table_name, COUNT(*) AS row_count FROM orderdetails;

SELECT * FROM customers LIMIT 10;
SELECT * FROM products;
SELECT * FROM orders LIMIT 10;
SELECT * FROM orderdetails LIMIT 10;


-- ----------------------------------------------------------------------------
-- PHASE 3: Initial Data Exploration
-- ----------------------------------------------------------------------------

SELECT
    MIN(order_date) AS earliest_order_date,
    MAX(order_date) AS latest_order_date,
    COUNT(*) AS total_orders
FROM orders;

SELECT
    location,
    COUNT(*) AS customer_count
FROM customers
GROUP BY location
ORDER BY customer_count DESC, location ASC;

SELECT
    category,
    COUNT(*) AS product_count,
    MIN(price) AS min_price,
    MAX(price) AS max_price
FROM products
GROUP BY category
ORDER BY category ASC;

SELECT
    COUNT(*) AS total_line_items,
    MIN(quantity) AS min_quantity,
    MAX(quantity) AS max_quantity,
    ROUND(AVG(quantity), 2) AS avg_quantity,
    MIN(price_per_unit) AS min_unit_price,
    MAX(price_per_unit) AS max_unit_price
FROM orderdetails;


-- ----------------------------------------------------------------------------
-- PHASE 4: Data Quality Assessment
-- ----------------------------------------------------------------------------

-- NULL checks across all 4 tables
SELECT
    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
    SUM(CASE WHEN name IS NULL THEN 1 ELSE 0 END) AS null_name,
    SUM(CASE WHEN location IS NULL THEN 1 ELSE 0 END) AS null_location
FROM customers;

SELECT
    SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN name IS NULL THEN 1 ELSE 0 END) AS null_name,
    SUM(CASE WHEN category IS NULL THEN 1 ELSE 0 END) AS null_category,
    SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS null_price
FROM products;

SELECT
    SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END) AS null_order_id,
    SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) AS null_order_date,
    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
    SUM(CASE WHEN total_amount IS NULL THEN 1 ELSE 0 END) AS null_total_amount
FROM orders;

SELECT
    SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END) AS null_order_id,
    SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN quantity IS NULL THEN 1 ELSE 0 END) AS null_quantity,
    SUM(CASE WHEN price_per_unit IS NULL THEN 1 ELSE 0 END) AS null_price_per_unit
FROM orderdetails;

-- Duplicate order_id check
SELECT
    order_id,
    COUNT(*) AS occurrences
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Finding: 24 distinct line-item combinations (48 rows total) repeat identically
-- across order_id, product_id, quantity, and price_per_unit (and 131 rows
-- share the same order_id + product_id). However, all 200 orders reconcile
-- with 0 mismatches against orders.total_amount (19,783,000 total revenue),
-- so raw rows are preserved without guessing or deleting records.
-- Exact duplicate line-item groups check
SELECT
    order_id,
    product_id,
    quantity,
    price_per_unit,
    COUNT(*) AS duplicate_count
FROM orderdetails
GROUP BY order_id, product_id, quantity, price_per_unit
HAVING COUNT(*) > 1
ORDER BY order_id, product_id;

-- Zero or negative value checks
SELECT 'products.price <= 0' AS check_name, COUNT(*) AS issue_count
FROM products WHERE price <= 0
UNION ALL
SELECT 'orders.total_amount <= 0' AS check_name, COUNT(*) AS issue_count
FROM orders WHERE total_amount <= 0
UNION ALL
SELECT 'orderdetails.quantity <= 0' AS check_name, COUNT(*) AS issue_count
FROM orderdetails WHERE quantity <= 0
UNION ALL
SELECT 'orderdetails.price_per_unit <= 0' AS check_name, COUNT(*) AS issue_count
FROM orderdetails WHERE price_per_unit <= 0;

-- Orphaned foreign-key checks
SELECT 'orders with unknown customer_id' AS check_name, COUNT(*) AS issue_count
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'orderdetails with unknown order_id' AS check_name, COUNT(*) AS issue_count
FROM orderdetails od
LEFT JOIN orders o ON od.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'orderdetails with unknown product_id' AS check_name, COUNT(*) AS issue_count
FROM orderdetails od
LEFT JOIN products p ON od.product_id = p.product_id
WHERE p.product_id IS NULL;

-- Order total vs. line-item sum reconciliation
SELECT
    o.order_id,
    o.total_amount AS recorded_order_total,
    COALESCE(SUM(od.quantity * od.price_per_unit), 0) AS line_items_total,
    o.total_amount - COALESCE(SUM(od.quantity * od.price_per_unit), 0) AS difference
FROM orders o
LEFT JOIN orderdetails od ON o.order_id = od.order_id
GROUP BY o.order_id, o.total_amount
HAVING o.total_amount <> COALESCE(SUM(od.quantity * od.price_per_unit), 0);


-- ----------------------------------------------------------------------------
-- PHASE 5: Working Tables with Derived Reporting Fields
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS stg_orders AS
SELECT
    order_id,
    order_date,
    DATE_FORMAT(order_date, '%Y-%m') AS order_month,
    customer_id,
    total_amount
FROM orders;

CREATE TABLE IF NOT EXISTS stg_orderdetails AS
SELECT
    order_id,
    product_id,
    quantity,
    price_per_unit,
    quantity * price_per_unit AS line_revenue
FROM orderdetails;

SELECT 'stg_orders' AS table_name, COUNT(*) AS row_count FROM stg_orders
UNION ALL
SELECT 'stg_orderdetails' AS table_name, COUNT(*) AS row_count FROM stg_orderdetails;


-- ----------------------------------------------------------------------------
-- PHASE 6: Core Analytical Summaries
-- ----------------------------------------------------------------------------

SELECT
    COUNT(order_id) AS total_orders,
    COUNT(DISTINCT customer_id) AS ordering_customers,
    SUM(total_amount) AS total_revenue,
    ROUND(AVG(total_amount), 2) AS avg_order_value
FROM stg_orders;

SELECT
    order_month,
    COUNT(order_id) AS order_count,
    SUM(total_amount) AS monthly_revenue,
    ROUND(AVG(total_amount), 2) AS avg_order_value
FROM stg_orders
GROUP BY order_month
ORDER BY order_month ASC;

SELECT
    p.product_id,
    p.name AS product_name,
    p.category,
    p.price AS catalog_price,
    COUNT(sod.order_id) AS line_item_count,
    COALESCE(SUM(sod.quantity), 0) AS total_units_sold,
    COALESCE(SUM(sod.line_revenue), 0) AS total_revenue
FROM products p
LEFT JOIN stg_orderdetails sod ON p.product_id = sod.product_id
GROUP BY p.product_id, p.name, p.category, p.price
ORDER BY total_revenue DESC;

SELECT
    p.category,
    COUNT(DISTINCT p.product_id) AS products_in_category,
    COALESCE(SUM(sod.quantity), 0) AS total_units_sold,
    COALESCE(SUM(sod.line_revenue), 0) AS category_revenue
FROM products p
LEFT JOIN stg_orderdetails sod ON p.product_id = sod.product_id
GROUP BY p.category
ORDER BY category_revenue DESC;


-- ----------------------------------------------------------------------------
-- PHASE 7: Business Questions Across the Four Verticals
-- ----------------------------------------------------------------------------

-- [Customer Insights] Cities generating the most orders and revenue
SELECT
    c.location AS city,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(DISTINCT so.customer_id) AS active_ordering_customers,
    COUNT(so.order_id) AS total_orders,
    COALESCE(SUM(so.total_amount), 0) AS total_revenue
FROM customers c
LEFT JOIN stg_orders so ON c.customer_id = so.customer_id
GROUP BY c.location
ORDER BY total_revenue DESC, total_orders DESC;

-- [Customer Insights] Top 10 customers by total spend
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.location,
    COUNT(so.order_id) AS order_count,
    SUM(so.total_amount) AS total_spent
FROM customers c
INNER JOIN stg_orders so ON c.customer_id = so.customer_id
GROUP BY c.customer_id, c.name, c.location
ORDER BY total_spent DESC, order_count DESC
LIMIT 10;

-- [Customer Insights] Registered customers with zero orders
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.location
FROM customers c
LEFT JOIN stg_orders so ON c.customer_id = so.customer_id
WHERE so.order_id IS NULL
ORDER BY c.customer_id ASC;

-- [Product Analysis] Product comparison by units sold, revenue, and tier
SELECT
    p.product_id,
    p.name AS product_name,
    p.category,
    COALESCE(SUM(sod.quantity), 0) AS total_units_sold,
    COALESCE(SUM(sod.line_revenue), 0) AS total_revenue,
    CASE
        WHEN COALESCE(SUM(sod.line_revenue), 0) >= 5000000 THEN 'High Revenue (50L+)'
        WHEN COALESCE(SUM(sod.line_revenue), 0) >= 1000000 THEN 'Mid Revenue (10L-50L)'
        ELSE 'Lower Revenue (<10L)'
    END AS revenue_tier
FROM products p
LEFT JOIN stg_orderdetails sod ON p.product_id = sod.product_id
GROUP BY p.product_id, p.name, p.category
ORDER BY total_revenue DESC;

-- [Sales Optimization] Peak and lowest revenue months
SELECT
    order_month,
    COUNT(order_id) AS order_count,
    SUM(total_amount) AS monthly_revenue,
    ROUND(AVG(total_amount), 2) AS avg_order_value
FROM stg_orders
GROUP BY order_month
HAVING SUM(total_amount) = (
        SELECT MAX(m_rev)
        FROM (
            SELECT SUM(total_amount) AS m_rev
            FROM stg_orders
            GROUP BY order_month
        ) AS max_month
    )
    OR SUM(total_amount) = (
        SELECT MIN(m_rev)
        FROM (
            SELECT SUM(total_amount) AS m_rev
            FROM stg_orders
            GROUP BY order_month
        ) AS min_month
    );

-- [Inventory Management] High unit demand and order frequency by product
SELECT
    p.product_id,
    p.name AS product_name,
    p.category,
    p.price AS unit_price,
    COUNT(DISTINCT sod.order_id) AS distinct_orders_count,
    COUNT(sod.order_id) AS line_item_occurrences,
    COALESCE(SUM(sod.quantity), 0) AS total_units_demanded
FROM products p
LEFT JOIN stg_orderdetails sod ON p.product_id = sod.product_id
GROUP BY p.product_id, p.name, p.category, p.price
ORDER BY total_units_demanded DESC, distinct_orders_count DESC;

-- [Customer Insights] Customers with more than one order (repeat buyers)
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.location,
    COUNT(so.order_id) AS order_count,
    SUM(so.total_amount) AS total_spent
FROM customers c
INNER JOIN stg_orders so ON c.customer_id = so.customer_id
GROUP BY c.customer_id, c.name, c.location
HAVING COUNT(so.order_id) > 1
ORDER BY order_count DESC, total_spent DESC;

-- [Inventory Management] High-unit vs. high-revenue products
SELECT
    p.product_id,
    p.name AS product_name,
    p.category,
    p.price AS unit_price,
    COALESCE(SUM(sod.quantity), 0) AS total_units_sold,
    COALESCE(SUM(sod.line_revenue), 0) AS total_revenue
FROM products p
LEFT JOIN stg_orderdetails sod ON p.product_id = sod.product_id
GROUP BY p.product_id, p.name, p.category, p.price
ORDER BY total_units_sold DESC, total_revenue DESC;


-- ----------------------------------------------------------------------------
-- PHASE 8: Executive KPI Snapshot
-- ----------------------------------------------------------------------------

SELECT
    (SELECT COUNT(*) FROM customers) AS total_registered_customers,
    (SELECT COUNT(DISTINCT customer_id) FROM stg_orders) AS active_buying_customers,
    (SELECT COUNT(*) FROM stg_orders) AS total_orders,
    (SELECT SUM(total_amount) FROM stg_orders) AS total_revenue,
    (SELECT ROUND(AVG(total_amount), 2) FROM stg_orders) AS avg_order_value,
    (SELECT COALESCE(SUM(quantity), 0) FROM stg_orderdetails) AS total_units_sold;