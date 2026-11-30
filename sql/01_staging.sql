-- 01_staging.sql
-- Purpose: clean views on top of the raw tables. Raw data is never changed.
-- Metric definitions: see docs/metric_definitions.md
-- Delivered order = order_status = 'delivered' AND delivered date is not null.

CREATE SCHEMA IF NOT EXISTS staging;

-- ========== staging.orders ==========
-- Fixes types: pandas loaded all dates as text.
CREATE OR REPLACE VIEW staging.orders AS
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp::timestamp       AS purchase_ts,
    order_approved_at::timestamp              AS approved_ts,
    order_delivered_carrier_date::timestamp   AS carrier_ts,
    order_delivered_customer_date::timestamp  AS delivered_ts,
    order_estimated_delivery_date::date       AS estimated_date
FROM raw.orders;

-- Check: should return 99,441 rows, and real timestamps/dates
SELECT COUNT(*) AS rows, MIN(purchase_ts), MAX(purchase_ts), MIN(estimated_date), MAX(estimated_date)
FROM staging.orders;

-- ========== staging.order_reviews ==========
-- Rule: one review per order. Some orders have 2-3 reviews (547 orders),
-- so keep the most recent one. Ties are broken by creation date, then review_id.
CREATE OR REPLACE VIEW staging.order_reviews AS
WITH ranked AS (
    SELECT
        order_id,
        review_id,
        review_score,
        review_creation_date::timestamp     AS review_created_ts,
        review_answer_timestamp::timestamp  AS review_answered_ts,
        review_comment_message IS NOT NULL  AS has_comment,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY review_answer_timestamp::timestamp DESC,
                     review_creation_date::timestamp DESC,
                     review_id
        ) AS rn
    FROM raw.order_reviews
)
SELECT
    order_id,
    review_id,
    review_score,
    review_created_ts,
    review_answered_ts,
    has_comment
FROM ranked
WHERE rn = 1;

-- Check: one row per order; should be 98,673 rows and 98,673 distinct orders
SELECT COUNT(*) AS rows, COUNT(DISTINCT order_id) AS distinct_orders
FROM staging.order_reviews;


-- ========== staging.customers ==========
-- Restores leading zeros in zip prefixes (pandas read them as numbers),
-- and standardizes city (lowercase, trimmed) and state (uppercase, trimmed).
CREATE OR REPLACE VIEW staging.customers AS
SELECT
    customer_id,
    customer_unique_id,
    LPAD(customer_zip_code_prefix::text, 5, '0') AS customer_zip_prefix,
    LOWER(TRIM(customer_city))                   AS customer_city,
    UPPER(TRIM(customer_state))                  AS customer_state
FROM raw.customers;

-- ========== staging.order_items ==========
-- Converts money to exact numeric(10,2) so R$ totals add up exactly.
CREATE OR REPLACE VIEW staging.order_items AS
SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date::timestamp AS shipping_limit_ts,
    price::numeric(10,2)           AS price,
    freight_value::numeric(10,2)   AS freight_value
FROM raw.order_items;

-- Check: row counts match raw (99,441 customers; 112,650 items)
SELECT
    (SELECT COUNT(*) FROM staging.customers)   AS customers_rows,
    (SELECT COUNT(*) FROM staging.order_items) AS item_rows;

-- Check: total price in staging matches raw (rounded to cents)
SELECT
    (SELECT ROUND(SUM(price)::numeric, 2) FROM raw.order_items)     AS raw_total_price,
    (SELECT SUM(price)                    FROM staging.order_items) AS staging_total_price;