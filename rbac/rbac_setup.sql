-- ============================================================
-- RBAC Role Hierarchy Setup
-- ============================================================

-- 1. Create roles (hierarchy from top to bottom)
CREATE ROLE IF NOT EXISTS sysadmin;
CREATE ROLE IF NOT EXISTS analyst_admin;
CREATE ROLE IF NOT EXISTS data_analyst;
CREATE ROLE IF NOT EXISTS data_engineer;
CREATE ROLE IF NOT EXISTS readonly_user;

-- 2. Grant hierarchy: sysadmin owns everything
GRANT ROLE analyst_admin TO ROLE sysadmin;

-- 3. Grant role inheritance
GRANT ROLE data_analyst TO ROLE analyst_admin;
GRANT ROLE readonly_user TO ROLE data_analyst;
GRANT ROLE data_engineer TO ROLE analyst_admin;

-- 4. Database-level privileges
GRANT USAGE, MONITOR ON DATABASE snowflake_time_travel_lab TO ROLE sysadmin;
GRANT USAGE ON DATABASE snowflake_time_travel_lab TO ROLE analyst_admin;
GRANT USAGE ON DATABASE snowflake_time_travel_lab TO ROLE data_analyst;
GRANT USAGE ON DATABASE snowflake_time_travel_lab TO ROLE data_engineer;
GRANT USAGE ON DATABASE snowflake_time_travel_lab TO ROLE readonly_user;

-- 5. Schema-level privileges
GRANT USAGE ON ALL SCHEMAS IN DATABASE snowflake_time_travel_lab TO ROLE sysadmin;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.raw TO ROLE analyst_admin;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.staging TO ROLE analyst_admin;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.analytics TO ROLE analyst_admin;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.raw TO ROLE data_analyst;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.analytics TO ROLE data_analyst;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.raw TO ROLE data_engineer;
GRANT USAGE ON SCHEMA snowflake_time_travel_lab.staging TO ROLE data_engineer;
GRANT USAGE ON ALL SCHEMAS IN DATABASE snowflake_time_travel_lab TO ROLE readonly_user;

-- 6. Table-level privileges
-- data_analyst: SELECT on raw and analytics
GRANT SELECT ON ALL TABLES IN SCHEMA snowflake_time_travel_lab.raw TO ROLE data_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA snowflake_time_travel_lab.analytics TO ROLE data_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA snowflake_time_travel_lab.raw TO ROLE readonly_user;
GRANT SELECT ON ALL TABLES IN SCHEMA snowflake_time_travel_lab.analytics TO ROLE readonly_user;

-- data_engineer: SELECT + INSERT + CREATE on raw and staging
GRANT SELECT, INSERT, CREATE TABLE ON SCHEMA snowflake_time_travel_lab.raw TO ROLE data_engineer;
GRANT SELECT, INSERT, CREATE TABLE ON SCHEMA snowflake_time_travel_lab.staging TO ROLE data_engineer;

-- analyst_admin: full control on analytics + manage grants
GRANT ALL PRIVILEGES ON SCHEMA snowflake_time_travel_lab.analytics TO ROLE analyst_admin;
GRANT OWNERSHIP ON DATABASE snowflake_time_travel_lab TO ROLE sysadmin COPY CURRENT GRANTS;

-- 7. Future grants (auto-apply to new objects)
GRANT SELECT ON FUTURE TABLES IN SCHEMA snowflake_time_travel_lab.raw TO ROLE data_analyst;
GRANT SELECT ON FUTURE TABLES IN SCHEMA snowflake_time_travel_lab.analytics TO ROLE data_analyst;
GRANT SELECT, INSERT ON FUTURE TABLES IN SCHEMA snowflake_time_travel_lab.staging TO ROLE data_engineer;

-- 8. Warehouse grants
GRANT USAGE ON WAREHOUSE compute_wh TO ROLE data_analyst;
GRANT USAGE ON WAREHOUSE compute_wh TO ROLE data_engineer;
GRANT USAGE ON WAREHOUSE compute_wh TO ROLE readonly_user;
GRANT OPERATE, USAGE ON WAREHOUSE compute_wh TO ROLE analyst_admin;
GRANT OPERATE, USAGE ON WAREHOUSE compute_wh TO ROLE sysadmin;

-- 9. Create users and assign roles (demo)
-- CREATE USER analyst_user PASSWORD = 'SecurePass123' DEFAULT_ROLE = data_analyst MUST_CHANGE_PASSWORD = TRUE;
-- CREATE USER engineer_user PASSWORD = 'EngineerPass456' DEFAULT_ROLE = data_engineer MUST_CHANGE_PASSWORD = TRUE;
-- GRANT ROLE data_analyst TO USER analyst_user;
-- GRANT ROLE data_engineer TO USER engineer_user;

-- 10. Row-level security example: restrict sales to assigned regions
CREATE OR REPLACE ROW ACCESS POLICY sales_region_filter ON raw.sales
    BEFORE (INSERT OR UPDATE) AS (VALIDATE_DEPENDENT_CLAIM(
        is_allowed_region(region),
        'region',
        region
    ));

-- 11. Masking policy: PII protection
CREATE OR REPLACE MASKING POLICY mask_email AS (val STRING) RETURNS STRING ->
    CASE
        WHEN CURRENT_ROLE() IN ('SYSADMIN', 'ANALYST_ADMIN') THEN val
        ELSE REGEXP_REPLACE(val, '.+@', '***@')
    END;

ALTER TABLE raw.customers MODIFY COLUMN email SET MASKING POLICY mask_email;

-- 12. Verify role hierarchy
SHOW GRANTS OF ROLE data_analyst;
SHOW GRANTS OF ROLE data_engineer;
SHOW GRANTS TO ROLE sysadmin;

SELECT 'RBAC setup complete. Review SHOW GRANTS for verification.';
