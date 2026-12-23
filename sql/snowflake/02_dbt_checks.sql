-- Run in Snowsight after `dbt build --target snowflake`. All numbers must equal the PostgreSQL build.

-- Snowflake dbt build vs PostgreSQL reference numbers
use warehouse ECOMMERCE_WH;

-- 1) fact_orders key numbers (expect 99,441 / 96,470 / 98,673 / 13591643.70)
select
    count(*)                 as orders,
    count_if(is_delivered)   as delivered,      -- Snowflake's version of count(*) filter (where ...)
    count_if(has_review)     as with_review,
    sum(order_value)         as total_order_value
from ECOMMERCE.ANALYTICS.FACT_ORDERS;

-- 2) dimensions and staging (expect 852 / 99,441 / 23,995 / 98,673)
select
    (select count(*) from ECOMMERCE.ANALYTICS.DIM_DATE)                                 as date_rows,
    (select count(*) from ECOMMERCE.ANALYTICS.DIM_CUSTOMER)                             as customer_rows,
    (select count(*) from ECOMMERCE.ANALYTICS.DIM_CUSTOMER
       where customer_zip_prefix like '0%')                                             as zips_with_0,
    (select count(*) from ECOMMERCE.ANALYTICS.STG_ORDER_REVIEWS)                        as reviews_one_per_order;

-- 3) dim_date labels look the same as PostgreSQL? (expect Jan/Sep..., Mon/Thu..., weekend true on Sat/Sun)
select date_key, full_date, month_name, year_month, weekday, is_weekend, in_trend_window
from ECOMMERCE.ANALYTICS.DIM_DATE
order by full_date
limit 7;