-- 04_dbt_vs_v1_checks.sql
-- Purpose: prove the dbt pipeline (schema dbt_dev) matches the hand-written v1 (schemas staging, analytics).
-- Run in PostgreSQL after `dbt build`. Every "differences" query must return 0 rows.
-- Method: matching row counts + EXCEPT in one direction (rows in dbt that are not in v1) = identical content.

-- ===== Staging =====

-- stg_orders: expect 99,441 = 99,441
select (select count(*) from dbt_dev.stg_orders) as dbt_rows,
       (select count(*) from staging.orders)     as v1_rows;
select * from dbt_dev.stg_orders except select * from staging.orders;               -- expect 0 rows

-- stg_order_reviews: one review per order, expect 98,673 = 98,673 = 98,673
select (select count(*)                 from dbt_dev.stg_order_reviews) as dbt_rows,
       (select count(distinct order_id) from dbt_dev.stg_order_reviews) as dbt_distinct_orders,
       (select count(*)                 from staging.order_reviews)     as v1_rows;
select * from dbt_dev.stg_order_reviews except select * from staging.order_reviews; -- expect 0 rows

-- stg_customers and stg_order_items: expect 99,441; 23,995 zips with leading 0; 112,650 items; R$13,591,643.70
select (select count(*) from dbt_dev.stg_customers)                                     as dbt_customers,
       (select count(*) from staging.customers)                                         as v1_customers,
       (select count(*) from dbt_dev.stg_customers where customer_zip_prefix like '0%') as dbt_zips_with_0,
       (select count(*) from dbt_dev.stg_order_items)                                   as dbt_items,
       (select count(*) from staging.order_items)                                       as v1_items,
       (select sum(price) from dbt_dev.stg_order_items)                                 as dbt_total_price;
select * from dbt_dev.stg_customers   except select * from staging.customers;     -- expect 0 rows
select * from dbt_dev.stg_order_items except select * from staging.order_items;   -- expect 0 rows

-- ===== Marts (star schema) =====

-- dim_customer: expect 99,441 = 99,441
select (select count(*) from dbt_dev.dim_customer)   as dbt_rows,
       (select count(*) from analytics.dim_customer) as v1_rows;
select * from dbt_dev.dim_customer except select * from analytics.dim_customer;   -- expect 0 rows

-- dim_date: expect 852 rows, 2016-09-01 to 2018-12-31
select count(*) as dbt_rows, min(full_date) as first_day, max(full_date) as last_day
from dbt_dev.dim_date;
select * from dbt_dev.dim_date except select * from analytics.dim_date;           -- expect 0 rows

-- fact_orders: expect 99,441 orders, 96,470 delivered, 98,673 with a review, R$13,591,643.70
select count(*)                             as orders,
       count(*) filter (where is_delivered) as delivered,
       count(*) filter (where has_review)   as with_review,
       sum(order_value)                     as total_order_value
from dbt_dev.fact_orders;
select * from dbt_dev.fact_orders except select * from analytics.fact_orders;     -- expect 0 rows