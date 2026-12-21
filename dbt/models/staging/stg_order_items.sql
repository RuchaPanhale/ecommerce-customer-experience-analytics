-- stg_order_items.sql
-- One row per item in an order. Money as exact numeric(10,2) so R$ totals add up exactly.
-- Same logic as v1 staging.order_items (sql/01_staging.sql).

select
    order_id,
    order_item_id,                                     -- 1, 2, 3... within the order
    product_id,
    seller_id,
    shipping_limit_date::timestamp as shipping_limit_ts,
    price::numeric(10,2)           as price,           -- float -> exact R$
    freight_value::numeric(10,2)   as freight_value
from {{ source('raw', 'order_items') }}