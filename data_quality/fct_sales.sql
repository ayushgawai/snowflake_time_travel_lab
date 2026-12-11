-- dbt model: analytics/fct_sales.sql
-- Fact table with enriched sales data

{{ config(materialized='table', tags=['analytics']) }}

WITH sales_clean AS (
    SELECT * FROM {{ ref('stg_sales') }}
),

enriched AS (
    SELECT
        s.sale_id,
        s.product_name_clean,
        s.category,
        s.quantity,
        s.unit_price_clean,
        s.sale_date,
        s.region_clean,
        s.created_at,
        (s.quantity * s.unit_price_clean) AS total_revenue,
        CASE
            WHEN s.quantity * s.unit_price_clean > 5000 THEN 'High'
            WHEN s.quantity * s.unit_price_clean > 1000 THEN 'Medium'
            ELSE 'Low'
        END AS revenue_bucket
    FROM sales_clean s
)

SELECT * FROM enriched
