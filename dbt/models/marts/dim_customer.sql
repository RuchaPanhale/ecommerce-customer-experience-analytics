-- dim_customer.sql
-- Customer dimension: one row per customer_id (one per order), with location.
-- customer_unique_id = the real person (96,096 people).
-- Same logic as v1 analytics.dim_customer (sql/02_star_schema.sql).

select
    customer_id,           -- key: what fact_orders joins on
    customer_unique_id,    -- the real person
    customer_zip_prefix,   -- already 5 characters with leading zeros (from staging)
    customer_city,
    customer_state
from {{ ref('stg_customers') }}