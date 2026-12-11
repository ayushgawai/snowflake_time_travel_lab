-- ============================================================
-- Semantic Views for BI / Natural Language Querying
-- ============================================================

USE SCHEMA snowflake_time_travel_lab.analytics;

-- Semantic View 1: Sales Performance
-- Enables natural language: "Show me sales by region for last week"
CREATE OR REPLACE SEMANTIC VIEW sales_performance AS
SELECT
    s.sale_id,
    s.product_name,
    s.category,
    s.quantity,
    s.unit_price,
    (s.quantity * s.unit_price) AS revenue,
    s.sale_date,
    EXTRACT(YEAR FROM s.sale_date) AS sale_year,
    EXTRACT(MONTH FROM s.sale_date) AS sale_month,
    EXTRACT(DAY FROM s.sale_date) AS sale_day,
    s.region,
    p.list_price,
    (s.unit_price - p.list_price) AS price_variance,
    c.full_name AS customer_name,
    c.tier AS customer_tier,
    c.signup_date
FROM snowflake_time_travel_lab.raw.sales s
JOIN snowflake_time_travel_lab.raw.products p ON s.product_name = p.product_name
LEFT JOIN snowflake_time_travel_lab.raw.customers c ON s.sale_id = c.customer_id;

-- Add semantic annotations
ALTER SEMANTIC VIEW sales_performance MODIFY COLUMN sale_date SET COMMENT = 'Date the sale occurred';
ALTER SEMANTIC VIEW sales_performance MODIFY COLUMN region SET COMMENT = 'Sales region: US-East, US-West, EU-West, APAC, LATAM';
ALTER SEMANTIC VIEW sales_performance MODIFY COLUMN revenue SET COMMENT = 'Total revenue = quantity * unit_price';
ALTER SEMANTIC VIEW sales_performance MODIFY COLUMN category SET COMMENT = 'Product category classification';
ALTER SEMANTIC VIEW sales_performance MODIFY COLUMN customer_tier SET COMMENT = 'Customer loyalty tier';

-- Semantic View 2: Customer Analytics
CREATE OR REPLACE SEMANTIC VIEW customer_analytics AS
SELECT
    c.customer_id,
    c.full_name,
    c.email,
    c.signup_date,
    c.tier,
    EXTRACT(YEAR FROM c.signup_date) AS signup_year,
    EXTRACT(MONTH FROM c.signup_date) AS signup_month,
    COUNT(s.sale_id) AS total_orders,
    SUM(s.quantity) AS total_quantity,
    SUM(s.quantity * s.unit_price) AS total_spent,
    AVG(s.quantity * s.unit_price) AS avg_order_value,
    MAX(s.sale_date) AS last_purchase_date,
    DATEDIFF('day', c.signup_date, CURRENT_DATE()) AS days_since_signup
FROM snowflake_time_travel_lab.raw.customers c
LEFT JOIN snowflake_time_travel_lab.raw.sales s ON c.customer_id = s.customer_id
GROUP BY c.customer_id, c.full_name, c.email, c.signup_date, c.tier;

ALTER SEMANTIC VIEW customer_analytics MODIFY COLUMN total_spent SET COMMENT = 'Total lifetime spend';
ALTER SEMANTIC VIEW customer_analytics MODIFY COLUMN avg_order_value SET COMMENT = 'Average order value';
ALTER SEMANTIC VIEW customer_analytics MODIFY COLUMN tier SET COMMENT = 'Customer tier: Bronze, Silver, Gold';

-- Semantic View 3: Product Performance
CREATE OR REPLACE SEMANTIC VIEW product_performance AS
SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.list_price,
    p.active,
    COUNT(s.sale_id) AS units_sold,
    SUM(s.quantity) AS total_quantity_sold,
    SUM(s.quantity * s.unit_price) AS total_revenue,
    AVG(s.unit_price) AS avg_sale_price,
    COUNT(DISTINCT s.region) AS regions_sold_in,
    MIN(s.sale_date) AS first_sale_date,
    MAX(s.sale_date) AS last_sale_date
FROM snowflake_time_travel_lab.raw.products p
LEFT JOIN snowflake_time_travel_lab.raw.sales s ON p.product_name = s.product_name
GROUP BY p.product_id, p.product_name, p.category, p.list_price, p.active;

ALTER SEMANTIC VIEW product_performance MODIFY COLUMN total_revenue SET COMMENT = 'Total revenue from all sales';
ALTER SEMANTIC VIEW product_performance MODIFY COLUMN units_sold SET COMMENT = 'Number of sale records';

-- Semantic View 4: Regional Dashboard
CREATE OR REPLACE SEMANTIC VIEW regional_dashboard AS
SELECT
    region,
    sale_date,
    EXTRACT(YEAR FROM sale_date) AS year,
    EXTRACT(MONTH FROM sale_date) AS month,
    COUNT(*) AS transaction_count,
    SUM(quantity) AS total_quantity,
    SUM(quantity * unit_price) AS total_revenue,
    AVG(unit_price) AS avg_price,
    COUNT(DISTINCT product_name) AS unique_products
FROM snowflake_time_travel_lab.raw.sales
GROUP BY region, sale_date;

-- Semantic View 5: Time-travel aware view
-- Demonstrates time-travel comparison in a semantic layer
CREATE OR REPLACE SEMANTIC VIEW sales_time_comparison AS
SELECT
    sale_date,
    region,
    category,
    product_name,
    quantity,
    unit_price,
    (quantity * unit_price) AS revenue
FROM snowflake_time_travel_lab.raw.sales;

-- Verify semantic views
SHOW SEMANTIC VIEWS IN SCHEMA snowflake_time_travel_lab.analytics;

-- Query semantic view
SELECT * FROM sales_performance LIMIT 10;

SELECT 'Semantic views created successfully.';
