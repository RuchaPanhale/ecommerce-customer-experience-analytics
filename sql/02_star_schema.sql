-- 02_star_schema.sql
-- Purpose: build the star schema in the analytics schema from the staging views.
-- Metric definitions: see docs/metric_definitions.md
-- Tables: dim_date, dim_customer, fact_orders. Rerunnable: tables are dropped and rebuilt.

CREATE SCHEMA IF NOT EXISTS analytics;

-- Drop in reverse order: the fact table depends on the dimensions
DROP TABLE IF EXISTS analytics.fact_orders;
DROP TABLE IF EXISTS analytics.dim_customer;
DROP TABLE IF EXISTS analytics.dim_date;

-- ========== dim_date: one row per calendar day ==========
CREATE TABLE analytics.dim_date (
    date_key         integer PRIMARY KEY,      -- YYYYMMDD, e.g. 20170315
    full_date        date    NOT NULL UNIQUE,
    year             smallint NOT NULL,
    month            smallint NOT NULL,
    month_name       text    NOT NULL,         -- Jan, Feb, ...
    year_month       text    NOT NULL,         -- 2017-03
    weekday          text    NOT NULL,         -- Mon, Tue, ...
    is_weekend       boolean NOT NULL,
    in_trend_window  boolean NOT NULL          -- Jan 2017 to Aug 2018
);

INSERT INTO analytics.dim_date
SELECT
    TO_CHAR(d, 'YYYYMMDD')::integer,
    d::date,
    EXTRACT(YEAR  FROM d),
    EXTRACT(MONTH FROM d),
    TO_CHAR(d, 'Mon'),
    TO_CHAR(d, 'YYYY-MM'),
    TO_CHAR(d, 'Dy'),
    EXTRACT(ISODOW FROM d) IN (6, 7),
    d >= DATE '2017-01-01' AND d < DATE '2018-09-01'
FROM generate_series(DATE '2016-09-01', DATE '2018-12-31', INTERVAL '1 day') AS d;

-- ========== dim_customer: one row per customer_id ==========
CREATE TABLE analytics.dim_customer (
    customer_id         text    PRIMARY KEY,
    customer_unique_id  text    NOT NULL,      -- the real person
    customer_zip_prefix char(5),
    customer_city       text,
    customer_state      char(2)
);

INSERT INTO analytics.dim_customer
SELECT customer_id, customer_unique_id, customer_zip_prefix, customer_city, customer_state
FROM staging.customers;

-- Check: dim_date should have 852 days; dim_customer 99,441 rows
SELECT
    (SELECT COUNT(*) FROM analytics.dim_date)     AS date_rows,
    (SELECT MIN(full_date) FROM analytics.dim_date) AS first_day,
    (SELECT MAX(full_date) FROM analytics.dim_date) AS last_day,
    (SELECT COUNT(*) FROM analytics.dim_customer) AS customer_rows;


-- ========== fact_orders: one row per order ==========
CREATE TABLE analytics.fact_orders (
    order_id           text     PRIMARY KEY,
    customer_id        text     NOT NULL REFERENCES analytics.dim_customer (customer_id),
    purchase_date_key  integer  NOT NULL REFERENCES analytics.dim_date (date_key),
    order_status       text     NOT NULL,
    purchase_ts        timestamp NOT NULL,
    approved_ts        timestamp,
    carrier_ts         timestamp,
    delivered_ts       timestamp,
    estimated_delivery_date date NOT NULL,
    is_delivered       boolean  NOT NULL,
    delivery_days      integer,            -- delivered date minus purchase date
    days_late          integer,            -- delivered date minus estimated date; <= 0 is on time
    is_late            boolean,            -- null when not delivered
    late_bucket        text,               -- On time, 1-3, 4-7, 8-14, 15+
    item_count         integer  NOT NULL,
    order_value        numeric(10,2),      -- sum of item price (R$); null if no items
    freight_value      numeric(10,2),      -- sum of item freight (R$)
    review_score       smallint,
    has_review         boolean  NOT NULL,
    has_comment        boolean  NOT NULL,
    CONSTRAINT chk_review_score  CHECK (review_score BETWEEN 1 AND 5),
    CONSTRAINT chk_order_value   CHECK (order_value >= 0),
    CONSTRAINT chk_late_only_if_delivered CHECK (is_delivered OR is_late IS NULL)
);

INSERT INTO analytics.fact_orders
WITH items AS (                              -- sum items to one row per order
    SELECT
        order_id,
        COUNT(*)           AS item_count,
        SUM(price)         AS order_value,
        SUM(freight_value) AS freight_value
    FROM staging.order_items
    GROUP BY order_id
),
base AS (                                    -- orders + delivered flag + date differences
    SELECT
        o.*,
        (o.order_status = 'delivered' AND o.delivered_ts IS NOT NULL) AS is_delivered,
        o.delivered_ts::date - o.purchase_ts::date AS raw_delivery_days,
        o.delivered_ts::date - o.estimated_date    AS raw_days_late
    FROM staging.orders o
)
SELECT
    b.order_id,
    b.customer_id,
    TO_CHAR(b.purchase_ts, 'YYYYMMDD')::integer,
    b.order_status,
    b.purchase_ts,
    b.approved_ts,
    b.carrier_ts,
    b.delivered_ts,
    b.estimated_date,
    b.is_delivered,
    CASE WHEN b.is_delivered THEN b.raw_delivery_days END,
    CASE WHEN b.is_delivered THEN b.raw_days_late END,
    CASE WHEN b.is_delivered THEN b.raw_days_late > 0 END,
    CASE
        WHEN NOT b.is_delivered   THEN NULL
        WHEN b.raw_days_late <= 0 THEN 'On time'
        WHEN b.raw_days_late <= 3 THEN '1-3'
        WHEN b.raw_days_late <= 7 THEN '4-7'
        WHEN b.raw_days_late <= 14 THEN '8-14'
        ELSE '15+'
    END,
    COALESCE(i.item_count, 0),
    i.order_value,
    i.freight_value,
    r.review_score,
    r.order_id IS NOT NULL,
    COALESCE(r.has_comment, false)
FROM base b
LEFT JOIN items i                  ON i.order_id = b.order_id
LEFT JOIN staging.order_reviews r  ON r.order_id = b.order_id;

-- Check: 99,441 orders; 96,470 delivered (96,478 minus 8 with no date);
-- 98,673 with a review; order value total R$13,591,643.70
SELECT
    COUNT(*)                                AS orders,
    COUNT(*) FILTER (WHERE is_delivered)    AS delivered,
    COUNT(*) FILTER (WHERE has_review)      AS with_review,
    SUM(order_value)                        AS total_order_value
FROM analytics.fact_orders;