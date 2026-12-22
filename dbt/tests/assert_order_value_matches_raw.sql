-- Fails if total order value differs from the raw item price total (v1 check #3)
-- Raw price is float in PostgreSQL, so it is cast to exact 2-decimal money first
select f.total as fact_total, r.total as raw_total
from      (select sum(order_value) as total
           from {{ ref('fact_orders') }})                                  f
cross join (select cast(sum(price) as numeric(14,2)) as total
           from {{ source('raw', 'order_items') }})                       r
where f.total <> r.total