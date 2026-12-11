-- ============================================================
-- Time Travel Demo - Query Examples
-- ============================================================

USE SCHEMA snowflake_time_travel_lab.raw;

-- 1. CURRENT snapshot - baseline
SELECT COUNT(*) AS current_row_count FROM sales;
SELECT CURRENT_TIMESTAMP() AS query_time;

-- 2. Time Travel: AT (specific timestamp) - query 1 hour ago
SELECT COUNT(*) AS row_count_1hr_ago
FROM sales AT (TIMESTAMP => DATEADD('hour', -1, CURRENT_TIMESTAMP()));

-- 3. Time Travel: BEFORE (timestamp) - state just before a change
-- Useful for: "What was the state before the bad DELETE ran?"
SELECT COUNT(*) AS row_count_before_1hr
FROM sales BEFORE (TIMESTAMP => DATEADD('hour', -1, CURRENT_TIMESTAMP()));

-- 4. Time Travel: OFFSET - relative seconds from now
-- Shows rows visible 5 minutes ago (negative = look back)
SELECT COUNT(*) AS row_count_5min_ago
FROM sales AT (OFFSET => -300);

-- 5. Time Travel: STATEMENT - query as of a specific statement ID
-- Useful for: comparing pre/post migration states
-- SELECT COUNT(*) FROM sales AT (STATEMENT => '<statement_id>');

-- 6. Time Travel: UNDROP table if accidentally dropped
-- DROP TABLE sales PURGE;
-- CREATE OR REPLACE TABLE sales AS SELECT * FROM raw.sales BEFORE (DROP => TRUE);

-- 7. Time Travel: UNDROP schema
-- CREATE SCHEMA IF NOT EXISTS sandbox;
-- DROP SCHEMA sandbox PURGE;
-- CREATE OR REPLACE SCHEMA sandbox CLONE raw;

-- 8. Time Travel: Clone at a historical point
CREATE OR REPLACE TABLE sales_snapshot_1hr_ago
CLONE sales AT (TIMESTAMP => DATEADD('hour', -1, CURRENT_TIMESTAMP()));

SELECT 'sales_snapshot_1hr_ago' AS table_name, COUNT(*) AS row_count FROM sales_snapshot_1hr_ago;

-- 9. Compare current vs historical row counts
SELECT
    (SELECT COUNT(*) FROM sales) AS current_rows,
    (SELECT COUNT(*) FROM sales_snapshot_1hr_ago) AS snapshot_rows,
    (SELECT COUNT(*) FROM sales) - (SELECT COUNT(*) FROM sales_snapshot_1hr_ago) AS difference;

-- 10. Time Travel: Query deleted records only
-- (Requires a known delete timestamp)
-- CREATE OR REPLACE TABLE recently_deleted_sales AS
-- SELECT * FROM raw.sales BEFORE (TIMESTAMP => '<known_delete_time>')
-- MINUS
-- SELECT * FROM raw.sales AT (TIMESTAMP => '<known_delete_time>');

-- 11. Historical data drill-down for audit
SELECT
    sale_date,
    COUNT(*) AS daily_sales_count,
    SUM(quantity * unit_price) AS daily_revenue
FROM sales
GROUP BY sale_date
ORDER BY sale_date DESC;

-- 12. Time Travel with JOIN across historical state
SELECT
    s.product_name,
    COUNT(*) AS order_count
FROM sales_snapshot_1hr_ago s
JOIN products p ON s.product_name = p.product_name
GROUP BY s.product_name
ORDER BY order_count DESC
LIMIT 10;

SELECT 'Time Travel queries executed successfully.';
