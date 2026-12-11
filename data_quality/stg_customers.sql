-- dbt model: staging/stg_customers.sql

{{ config(materialized='table', tags=['staging']) }}

SELECT
    customer_id,
    TRIM(UPPER(full_name))           AS full_name_clean,
    LOWER(TRIM(email))               AS email_clean,
    signup_date,
    UPPER(TRIM(tier))                AS tier_clean,
    created_at
FROM {{ source('raw', 'customers') }}
WHERE email LIKE '%@%.%'
  AND full_name IS NOT NULL
  AND signup_date IS NOT NULL
