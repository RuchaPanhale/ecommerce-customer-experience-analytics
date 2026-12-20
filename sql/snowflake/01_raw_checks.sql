-- 01_raw_checks.sql
-- Purpose: verify the Snowflake RAW load matches the source
-- Reference counts: docs/data_quality_report.md (PostgreSQL raw load)

USE WAREHOUSE ECOMMERCE_WH;

-- 1) Row counts per table, next to the expected number
SELECT 'customers'     AS table_name, COUNT(*) AS snowflake_rows,  99441 AS expected_rows FROM ECOMMERCE.RAW.CUSTOMERS
UNION ALL
SELECT 'orders',                      COUNT(*),                    99441                  FROM ECOMMERCE.RAW.ORDERS
UNION ALL
SELECT 'order_items',                 COUNT(*),                   112650                  FROM ECOMMERCE.RAW.ORDER_ITEMS
UNION ALL
SELECT 'order_reviews',               COUNT(*),                    99224                  FROM ECOMMERCE.RAW.ORDER_REVIEWS;


-- 2) Content checks vs docs/data_quality_report.md
SELECT 'orders: delivered but no delivered date' AS check_name,
       COUNT(*) AS snowflake_value, 8 AS expected_value
FROM ECOMMERCE.RAW.ORDERS
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL

UNION ALL
SELECT 'customers: nulls in unique_id/zip/city/state',
       COUNT(*), 0
FROM ECOMMERCE.RAW.CUSTOMERS
WHERE customer_unique_id IS NULL
   OR customer_zip_code_prefix IS NULL
   OR customer_city IS NULL
   OR customer_state IS NULL

UNION ALL
SELECT 'customers: distinct real people (unique_id)',
       COUNT(DISTINCT customer_unique_id), 96096
FROM ECOMMERCE.RAW.CUSTOMERS

UNION ALL
SELECT 'order_reviews: distinct review_id',
       COUNT(DISTINCT review_id), 98410
FROM ECOMMERCE.RAW.ORDER_REVIEWS

UNION ALL
-- 99,224 rows minus 551 extra rows (543 orders with 2 reviews, 4 with 3)
SELECT 'order_reviews: distinct orders reviewed',
       COUNT(DISTINCT order_id), 98673
FROM ECOMMERCE.RAW.ORDER_REVIEWS

UNION ALL
-- Bonus: proves VARCHAR kept leading zeros (PostgreSQL bigint lost these)
SELECT 'customers: zip codes starting with 0',
       COUNT(*), NULL
FROM ECOMMERCE.RAW.CUSTOMERS
WHERE customer_zip_code_prefix LIKE '0%';


-- 3) Contradiction check: canceled orders that still have a delivered date
SELECT 'orders: canceled but has delivered date' AS check_name,
       COUNT(*)                                  AS snowflake_value,
       6                                         AS expected_value
FROM ECOMMERCE.RAW.ORDERS
WHERE order_status = 'canceled'                       -- only canceled orders
  AND order_delivered_customer_date IS NOT NULL;      -- ...that have a date anyway