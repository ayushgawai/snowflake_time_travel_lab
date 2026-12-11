-- ============================================================
-- Snowflake Time Travel Lab - Setup Script
-- Creates database, schemas, sample tables, and test data
-- ============================================================

CREATE OR REPLACE DATABASE IF NOT EXISTS snowflake_time_travel_lab;
CREATE SCHEMA IF NOT EXISTS snowflake_time_travel_lab.raw;
CREATE SCHEMA IF NOT EXISTS snowflake_time_travel_lab.staging;
CREATE SCHEMA IF NOT EXISTS snowflake_time_travel_lab.analytics;
CREATE SCHEMA IF NOT EXISTS snowflake_time_travel_lab.semantic_views;

USE SCHEMA snowflake_time_travel_lab.raw;

-- Sales table with intentionally varied data for time-travel demos
CREATE OR REPLACE TABLE raw.sales (
    sale_id        NUMBER AUTOINCREMENT,
    product_name   STRING,
    category       STRING,
    quantity       INTEGER,
    unit_price     FLOAT,
    sale_date      DATE,
    region         STRING,
    created_at     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Customers table
CREATE OR REPLACE TABLE raw.customers (
    customer_id    NUMBER AUTOINCREMENT,
    full_name      STRING,
    email          STRING,
    signup_date    DATE,
    tier           STRING,
    created_at     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Products table
CREATE OR REPLACE TABLE raw.products (
    product_id     NUMBER AUTOINCREMENT,
    product_name   STRING,
    category       STRING,
    list_price     FLOAT,
    active         BOOLEAN DEFAULT TRUE,
    created_at     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Insert sample sales data (250 rows spanning ~30 days)
INSERT INTO raw.sales (product_name, category, quantity, unit_price, sale_date, region)
SELECT
    CASE (sale_id % 8)
        WHEN 0 THEN 'Widget Alpha'
        WHEN 1 THEN 'Gadget Beta'
        WHEN 2 THEN 'Tool Gamma'
        WHEN 3 THEN 'Device Delta'
        WHEN 4 THEN 'Module Epsilon'
        WHEN 5 THEN 'Sensor Zeta'
        WHEN 6 THEN 'Chip Eta'
        ELSE 'Board Theta'
    END AS product_name,
    CASE (sale_id % 4)
        WHEN 0 THEN 'Electronics'
        WHEN 1 THEN 'Hardware'
        WHEN 2 THEN 'Software'
        ELSE 'Accessories'
    END AS category,
    UNIFORM(1, 50, RANDOM(42))::INTEGER AS quantity,
    ROUND(UNIFORM(9.99, 499.99, RANDOM(99))::FLOAT, 2) AS unit_price,
    DATEADD('day', -UNIFORM(0, 30, RANDOM(7))::INTEGER, CURRENT_DATE()) AS sale_date,
    CASE (sale_id % 5)
        WHEN 0 THEN 'US-East'
        WHEN 1 THEN 'US-West'
        WHEN 2 THEN 'EU-West'
        WHEN 3 THEN 'APAC'
        ELSE 'LATAM'
    END AS region
FROM TABLE(GENERATOR(ROWCOUNT => 250)) g(sale_id);

-- Insert sample customers (100 rows)
INSERT INTO raw.customers (full_name, email, signup_date, tier)
SELECT
    CONCAT('Customer_', seq4()),
    CONCAT('cust', seq4(), '@example.com'),
    DATEADD('day', -UNIFORM(1, 365, RANDOM(11))::INTEGER, CURRENT_DATE()),
    CASE (seq4() % 3)
        WHEN 0 THEN 'Bronze'
        WHEN 1 THEN 'Silver'
        ELSE 'Gold'
    END
FROM TABLE(GENERATOR(ROWCOUNT => 100)) g(seq4);

-- Insert sample products (20 rows)
INSERT INTO raw.products (product_name, category, list_price)
VALUES
    ('Widget Alpha',   'Electronics',  299.99),
    ('Gadget Beta',    'Hardware',     149.50),
    ('Tool Gamma',     'Software',      89.99),
    ('Device Delta',   'Electronics',  449.00),
    ('Module Epsilon', 'Accessories',   59.99),
    ('Sensor Zeta',    'Hardware',     199.00),
    ('Chip Eta',       'Electronics',  399.99),
    ('Board Theta',    'Accessories',  129.50),
    ('Widget Prime',   'Electronics',  349.99),
    ('Gadget Sigma',   'Hardware',     179.00),
    ('Tool Lambda',    'Software',     109.99),
    ('Device Omega',   'Electronics',  549.00),
    ('Module Iota',    'Accessories',   79.99),
    ('Sensor Phi',     'Hardware',     229.00),
    ('Chip Xi',        'Electronics',  459.99),
    ('Board Psi',      'Accessories',  159.50),
    ('Widget Delta',   'Electronics',  319.99),
    ('Gadget Rho',     'Hardware',     169.00),
    ('Tool Mu',        'Software',      99.99),
    ('Device Nu',      'Electronics',  479.00);

-- Verify data loads
SELECT 'Sales' AS table_name, COUNT(*) AS row_count FROM raw.sales
UNION ALL
SELECT 'Customers', COUNT(*) FROM raw.customers
UNION ALL
SELECT 'Products', COUNT(*) FROM raw.products;

SELECT 'Setup complete. Time Travel retention: 1 day (default for standard edition).';
