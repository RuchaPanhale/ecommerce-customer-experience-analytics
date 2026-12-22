-- Fails if fact_orders does not have exactly one row per raw order (v1 check #1)
select f.n as fact_rows, r.n as raw_rows
from      (select count(*) as n from {{ ref('fact_orders') }})   f
cross join (select count(*) as n from {{ source('raw', 'orders') }}) r
where f.n <> r.n