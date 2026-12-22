-- Fails if orders with a review differ from distinct reviewed orders in raw (v1 check #5)
select f.n as fact_reviewed, r.n as raw_reviewed
from      (select count(*) as n from {{ ref('fact_orders') }} where has_review)          f
cross join (select count(distinct order_id) as n from {{ source('raw', 'order_reviews') }}) r
where f.n <> r.n