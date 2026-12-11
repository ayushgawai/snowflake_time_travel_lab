-- ============================================================
-- Snowflake Cortex AI - Agent & Model Setup
-- ============================================================

USE SCHEMA snowflake_time_travel_lab.analytics;

-- 1. Create Cortex Search Service on sales data
CREATE OR REPLACE CORTEX SEARCH SERVICE sales_search_service
    ON raw.sales
    ATTRIBUTES product_name, category, region
    WAREHOUSE = compute_wh
    TARGET_LAG = '1 hour';

-- 2. Create Cortex Complete setup (SQL completion model)
-- This creates a function to use Snowflake's LLM for SQL generation
CREATE OR REPLACE FUNCTION generate_sql_summary(prompt STRING)
RETURNS STRING
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.COMPLETE(
        'llama3.1-70b',
        'Generate a Snowflake SQL query for: ' || :prompt
    )
$$;

-- 3. Create a summary analysis view using Cortex
CREATE OR REPLACE VIEW cortex_sales_analysis AS
SELECT
    SNOWFLAKE.CORTEX.COMPLETE(
        'llama3.1-8b',
        'Summarize this sales data concisely: Product: ' || product_name ||
        ', Category: ' || category ||
        ', Qty: ' || quantity ||
        ', Price: ' || unit_price ||
        ', Region: ' || region
    ) AS ai_summary,
    product_name,
    category,
    quantity,
    unit_price,
    region,
    sale_date
FROM raw.sales
WHERE sale_date >= DATEADD('day', -7, CURRENT_DATE())
LIMIT 100;

-- 4. Semantic View Definition - enables natural language querying
-- Semantic views let BI tools generate natural language queries
CREATE OR REPLACE SEMANTIC VIEW sales_semantic_view AS
SELECT
    sale_id,
    product_name,
    category,
    quantity,
    unit_price,
    sale_date,
    region,
    (quantity * unit_price) AS total_revenue
FROM raw.sales
WHERE sale_date >= DATEADD('day', -90, CURRENT_DATE());

-- Add semantic annotations
ALTER SEMANTIC VIEW sales_semantic_view MODIFY COLUMN product_name
    SET COMMENT = 'Product name from catalog';
ALTER SEMANTIC VIEW sales_semantic_view MODIFY COLUMN category
    SET COMMENT = 'Product category classification';
ALTER SEMANTIC VIEW sales_semantic_view MODIFY COLUMN total_revenue
    SET COMMENT = 'Calculated: quantity * unit_price';

-- 5. Cortex Analyst - Natural language to SQL
-- Set up the stage for Cortex Analyst
CREATE OR REPLACE STAGE cortex_agent_stage DIRECTORY = (ENABLE = TRUE);

-- Upload semantic view YAML for Cortex Analyst
-- (This would be a YAML file defining the semantic layer)
-- PUT file://semantic_view.yaml @cortex_agent_stage;

-- Create Cortex Analyst function
CREATE OR REPLACE FUNCTION ask_sales_agent(question STRING)
RETURNS VARIANT
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.ANALYST_AGENT(
        '<sales_agent_spec_stage>',
        :question
    )
$$;

-- 6. Cortex Classifier - automatic categorization
CREATE OR REPLACE FUNCTION classify_product_category(product_name STRING)
RETURNS STRING
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        product_name,
        ARRAY_CONSTRUCT('Electronics', 'Hardware', 'Software', 'Accessories'),
        {'return_all_categories': false}
    )
$$;

-- Test classifier
SELECT classify_product_category('Super Widget Pro X200') AS ai_category;

-- 7. Cortex Translate (if multi-language data)
CREATE OR REPLACE FUNCTION translate_if_needed(text STRING, target_lang STRING DEFAULT 'en')
RETURNS STRING
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.TRANSLATE(:text, 'auto', :target_lang)
$$;

-- 8. Cortex Sentiment analysis for customer feedback
CREATE OR REPLACE FUNCTION analyze_customer_sentiment(feedback STRING)
RETURNS VARIANT
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.SENTIMENT(:feedback)
$$;

-- 9. Cortex Summarize - for long text fields
CREATE OR REPLACE FUNCTION summarize_text(long_text STRING)
RETURNS STRING
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.SUMMARIZE(
        :long_text,
        {'type': 'paragraph', 'length': 'short'}
    )
$$;

-- 10. Verify Cortex objects
SHOW CORTEX SEARCH SERVICES;
SHOW SEMANTIC VIEWS;

SELECT 'Cortex AI setup complete. Verify with SHOW commands above.';
