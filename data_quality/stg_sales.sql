-- dbt model: staging/stg_sales.sql
-- Cleans and standardizes raw sales data

{{ config(materialized='table', tags=['staging']) }}

SELECT
    sale_id,
    TRIM(UPPER(product_name))           AS product_name_clean,
    category,
    quantity,
    ROUND(unit_price, 2)               AS unit_price_clean,
    sale_date,
    UPPER(TRIM(region))                 AS region_clean,
    created_at
FROM {{ source('raw', 'sales') }}
WHERE quantity > 0
  AND unit_price > 0
  AND sale_date IS NOT NULL
  AND product_name IS NOT NULL
  AND region IS NOT NULL
