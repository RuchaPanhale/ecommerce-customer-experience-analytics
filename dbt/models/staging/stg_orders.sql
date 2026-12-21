-- stg_orders.sql
-- One clean row per order: real date types, short clear names. No rows removed.
-- Same logic as v1 staging.orders (sql/01_staging.sql).

select
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp::timestamp       as purchase_ts,    -- text -> timestamp
    order_approved_at::timestamp              as approved_ts,
    order_delivered_carrier_date::timestamp   as carrier_ts,     -- handed to delivery company
    order_delivered_customer_date::timestamp  as delivered_ts,   -- actually arrived
    order_estimated_delivery_date::date       as estimated_date  -- promised date (date only)
from {{ source('raw', 'orders') }}