-- Fails if delivered orders differ from profiling: 96,478 'delivered' minus 8 with no date (v1 check #4)
select count(*) as delivered_orders
from {{ ref('fact_orders') }}
where is_delivered
having count(*) <> 96470