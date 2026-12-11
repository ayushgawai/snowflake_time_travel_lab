-- ============================================================
-- Zero-Copy Cloning Demo
-- ============================================================

USE SCHEMA snowflake_time_travel_lab.raw;

-- 1. Full database clone (instant, zero-copy)
CREATE OR REPLACE DATABASE snowflake_lab_dev CLONE snowflake_time_travel_lab;
CREATE OR REPLACE DATABASE snowflake_lab_test CLONE snowflake_time_travel_lab;

-- 2. Schema-level clone
CREATE OR REPLACE SCHEMA dev_raw CLONE snowflake_time_travel_lab.raw;

-- 3. Table-level clone
CREATE OR REPLACE TABLE dev_sales CLONE raw.sales;
CREATE OR REPLACE TABLE dev_customers CLONE raw.customers;

-- 4. Clone with a WHERE clause (filtered clone)
CREATE OR REPLACE TABLE dev_sales_electronics CLONE raw.sales;
DELETE FROM dev_sales_electronics WHERE category != 'Electronics';

-- 5. Clone at a historical point in time
CREATE OR REPLACE TABLE sales_at_epoch CLONE raw.sales AT (TIMESTAMP => DATEADD('hour', -2, CURRENT_TIMESTAMP()));

-- 6. Branching workflow - simulate feature branching
-- main branch
CREATE OR REPLACE TABLE branch_feature_a_sales CLONE raw.sales;
-- feature_a modifies the cloned data independently
UPDATE branch_feature_a_sales SET region = 'US-Regional' WHERE region IN ('US-East', 'US-West');

-- main branch unchanged
SELECT COUNT(*) AS main_sales_count FROM raw.sales;
SELECT COUNT(*) AS feature_a_sales_count FROM branch_feature_a_sales;
SELECT COUNT(*) AS dev_sales_count FROM dev_sales;

-- 7. Clone into a different database with a renamed table
CREATE OR REPLACE TABLE snowflake_lab_dev.raw.staging_import CLONE snowflake_time_travel_lab.raw.sales;

-- 8. Clone with data masking applied via a view
CREATE OR REPLACE VIEW dev_raw.customers_masked AS
SELECT
    customer_id,
    LEFT(full_name, 1) || '***' AS full_name,
    LEFT(email, 3) || '***@***.***' AS email,
    signup_date,
    tier
FROM dev_raw.customers;

SELECT * FROM dev_raw.customers_masked LIMIT 5;

-- 9. Clone metadata: verify zero-copy (no data movement)
-- Metadata-only operation - cloning a table with 1M rows takes seconds
SHOW TABLES LIKE 'dev_sales' IN SCHEMA snowflake_time_travel_lab.raw;
SHOW TABLES LIKE 'branch_feature_a_sales' IN SCHEMA snowflake_time_travel_lab.raw;

-- 10. Promote dev table to main after validation
-- ALTER TABLE dev_sales SWAP WITH raw.sales_verified;

-- 11. Cloning hierarchy: database -> schema -> table
CREATE OR REPLACE DATABASE snowflake_lab_branch CLONE snowflake_time_travel_lab AT (OFFSET => -60);
CREATE OR REPLACE TABLE snowflake_lab_branch.raw.sales_recent CLONE snowflake_time_travel_lab.raw.sales;

-- 12. Cleanup (optional - keep for demo continuity)
-- DROP DATABASE snowflake_lab_dev;
-- DROP DATABASE snowflake_lab_test;
-- DROP DATABASE snowflake_lab_branch;

SELECT 'Cloning operations complete. All clones are zero-copy metadata operations.';
