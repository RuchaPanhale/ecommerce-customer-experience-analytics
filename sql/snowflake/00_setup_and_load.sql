-- 00_setup_and_load.sql
-- Purpose: build the Snowflake RAW layer (ELT "Extract + Load" step)
-- Run as ACCOUNTADMIN in a Snowsight SQL file, top to bottom.
-- Account region: AWS Canada Central (chosen by the trial sign-up; fine for public data)

-- 1) Compute: smallest standard warehouse, pauses after 60 s idle
--    WAREHOUSE_TYPE is set explicitly because this account defaults to ADAPTIVE
CREATE OR REPLACE WAREHOUSE ECOMMERCE_WH
    WAREHOUSE_TYPE      = 'STANDARD'
    WAREHOUSE_SIZE      = 'XSMALL'
    AUTO_SUSPEND        = 60
    AUTO_RESUME         = TRUE
    INITIALLY_SUSPENDED = TRUE;

USE WAREHOUSE ECOMMERCE_WH;

-- 2) Storage: one database, RAW for loaded files, ANALYTICS for dbt models
CREATE DATABASE IF NOT EXISTS ECOMMERCE;
CREATE SCHEMA IF NOT EXISTS ECOMMERCE.RAW;
CREATE SCHEMA IF NOT EXISTS ECOMMERCE.ANALYTICS;

-- 3) File format: rules for reading the Olist CSVs
--    Quoted fields matter: review comments contain commas and line breaks
CREATE OR REPLACE FILE FORMAT ECOMMERCE.RAW.OLIST_CSV
    TYPE                         = CSV
    FIELD_DELIMITER              = ','
    SKIP_HEADER                  = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    EMPTY_FIELD_AS_NULL          = TRUE
    NULL_IF                      = ('')
    ENCODING                     = 'UTF8';

-- 4) Internal stage: file "inbox" inside Snowflake
CREATE STAGE IF NOT EXISTS ECOMMERCE.RAW.OLIST_STAGE
    FILE_FORMAT = ECOMMERCE.RAW.OLIST_CSV
    DIRECTORY   = (ENABLE = TRUE);

-- 5) Upload (manual, in Snowsight): Ingestion > Add data > Load files into a Stage
--    Files from data/raw/: olist_customers_dataset.csv, olist_orders_dataset.csv,
--    olist_order_items_dataset.csv, olist_order_reviews_dataset.csv
LIST @ECOMMERCE.RAW.OLIST_STAGE;

-- 6) RAW tables: same columns and order as the CSVs; types chosen explicitly
--    (zip as VARCHAR keeps leading zeros; money as NUMBER(10,2); dates as TIMESTAMP_NTZ)
--    CREATE OR REPLACE empties the table, so rerunning this file reloads from scratch
CREATE OR REPLACE TABLE ECOMMERCE.RAW.CUSTOMERS (
    customer_id              VARCHAR,
    customer_unique_id       VARCHAR,
    customer_zip_code_prefix VARCHAR,
    customer_city            VARCHAR,
    customer_state           VARCHAR
);

CREATE OR REPLACE TABLE ECOMMERCE.RAW.ORDERS (
    order_id                      VARCHAR,
    customer_id                   VARCHAR,
    order_status                  VARCHAR,
    order_purchase_timestamp      TIMESTAMP_NTZ,
    order_approved_at             TIMESTAMP_NTZ,
    order_delivered_carrier_date  TIMESTAMP_NTZ,
    order_delivered_customer_date TIMESTAMP_NTZ,
    order_estimated_delivery_date TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE ECOMMERCE.RAW.ORDER_ITEMS (
    order_id            VARCHAR,
    order_item_id       INTEGER,
    product_id          VARCHAR,
    seller_id           VARCHAR,
    shipping_limit_date TIMESTAMP_NTZ,
    price               NUMBER(10,2),
    freight_value       NUMBER(10,2)
);

CREATE OR REPLACE TABLE ECOMMERCE.RAW.ORDER_REVIEWS (
    review_id               VARCHAR,
    order_id                VARCHAR,
    review_score            INTEGER,
    review_comment_title    VARCHAR,
    review_comment_message  VARCHAR,
    review_creation_date    TIMESTAMP_NTZ,
    review_answer_timestamp TIMESTAMP_NTZ
);

-- 7) Load: abort on any bad row so problems are visible, not skipped
COPY INTO ECOMMERCE.RAW.CUSTOMERS
    FROM @ECOMMERCE.RAW.OLIST_STAGE
    FILES = ('olist_customers_dataset.csv')
    FILE_FORMAT = (FORMAT_NAME = 'ECOMMERCE.RAW.OLIST_CSV')
    ON_ERROR = 'ABORT_STATEMENT';

COPY INTO ECOMMERCE.RAW.ORDERS
    FROM @ECOMMERCE.RAW.OLIST_STAGE
    FILES = ('olist_orders_dataset.csv')
    FILE_FORMAT = (FORMAT_NAME = 'ECOMMERCE.RAW.OLIST_CSV')
    ON_ERROR = 'ABORT_STATEMENT';

COPY INTO ECOMMERCE.RAW.ORDER_ITEMS
    FROM @ECOMMERCE.RAW.OLIST_STAGE
    FILES = ('olist_order_items_dataset.csv')
    FILE_FORMAT = (FORMAT_NAME = 'ECOMMERCE.RAW.OLIST_CSV')
    ON_ERROR = 'ABORT_STATEMENT';

COPY INTO ECOMMERCE.RAW.ORDER_REVIEWS
    FROM @ECOMMERCE.RAW.OLIST_STAGE
    FILES = ('olist_order_reviews_dataset.csv')
    FILE_FORMAT = (FORMAT_NAME = 'ECOMMERCE.RAW.OLIST_CSV')
    ON_ERROR = 'ABORT_STATEMENT';

-- Next: run 01_raw_checks.sql to verify row counts and content