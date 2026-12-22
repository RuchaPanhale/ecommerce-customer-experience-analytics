-- Fails (lists the orders) if any delivered order has no late_bucket (v1 check #6)
select order_id, days_late
from {{ ref('fact_orders') }}
where is_delivered
  and late_bucket is null