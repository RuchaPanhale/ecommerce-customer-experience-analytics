-- fact_orders.sql
-- Fact table: ONE ROW PER ORDER with delivery, money and review facts.
-- Metric definitions: docs/metric_definitions.md
-- Same logic as v1 analytics.fact_orders (sql/02_star_schema.sql).

with items as (                                   -- step 1: many items -> one row per order
    select
        order_id,
        count(*)           as item_count,
        sum(price)         as order_value,        -- R$, sum of item prices
        sum(freight_value) as freight_value       -- R$, shipping
    from {{ ref('stg_order_items') }}
    group by order_id
),

reviews as (                                      -- step 2: already one review per order
    select order_id, review_score, has_comment
    from {{ ref('stg_order_reviews') }}
),

base as (                                         -- step 3: orders + delivered flag + raw day differences
    select
        o.*,
        (o.order_status = 'delivered' and o.delivered_ts is not null) as is_delivered,
        o.delivered_ts::date - o.purchase_ts::date as raw_delivery_days,  -- whole days
        o.delivered_ts::date - o.estimated_date    as raw_days_late       -- <= 0 means on time
    from {{ ref('stg_orders') }} o
)

select                                            -- step 4: final columns
    b.order_id,
    b.customer_id,                                                        -- links to dim_customer
    to_char(b.purchase_ts, 'YYYYMMDD')::integer      as purchase_date_key, -- links to dim_date
    b.order_status,
    b.purchase_ts,
    b.approved_ts,
    b.carrier_ts,
    b.delivered_ts,
    b.estimated_date                                 as estimated_delivery_date,
    b.is_delivered,

    -- delivery metrics: only defined for delivered orders, NULL otherwise
    case when b.is_delivered then b.raw_delivery_days end  as delivery_days,
    case when b.is_delivered then b.raw_days_late end      as days_late,
    case when b.is_delivered then b.raw_days_late > 0 end  as is_late,
    case
        when not b.is_delivered    then null
        when b.raw_days_late <= 0  then 'On time'
        when b.raw_days_late <= 3  then '1-3'
        when b.raw_days_late <= 7  then '4-7'
        when b.raw_days_late <= 14 then '8-14'
        else '15+'
    end                                                    as late_bucket,

    -- money: orders with no items get item_count 0 and NULL value
    coalesce(i.item_count, 0)                              as item_count,
    i.order_value,
    i.freight_value,

    -- review: orders with no review get NULL score
    r.review_score,
    r.order_id is not null                                 as has_review,
    coalesce(r.has_comment, false)                         as has_comment

from base b
left join items   i on i.order_id = b.order_id        -- keep orders with no items
left join reviews r on r.order_id = b.order_id        -- keep orders with no review