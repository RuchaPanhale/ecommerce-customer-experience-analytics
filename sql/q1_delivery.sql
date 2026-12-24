-- q1_delivery.sql
-- Stakeholder: Ops manager - "How reliable are our deliveries? Which regions are worst?"
-- Data: dbt marts (dbt_dev). Metric definitions: docs/metric_definitions.md
-- Delivered order = order_status 'delivered' AND delivered date not null (is_delivered)
-- On time = delivered date on or before the promised date (days_late <= 0); late = days_late > 0

-- Finding 6 (overall reliability): Of 96,470 delivered orders, 89,936 (93.2%) arrived on or before the promised date and 6,534 (6.8%) arrived late.
-- Finding 7 (reliability over time): The monthly on-time rate ranged from 81.0% (March 2018, 1,328 late of 7,003) to 98.8% (June 2018). The three weakest months were March 2018 (81.0%), February 2018 (85.9%) and November 2017 (87.6%); most other months were above 93%.
-- Finding 8 (worst regions): On-time rates by state range from 78.6% (AL, 397 orders) to 97.2% (AM, 145 orders). Among states with at least 500 delivered orders, the weakest are MA (82.6%, 717 orders), CE (86.2%, 1,279), BA (87.8%, 3,256) and RJ (87.9%, 12,350). RJ has the second-highest number of late orders (1,495), after SP (1,820), even though SP has over 3x the delivered orders (40,494). The large South/Southeast markets PR (96.0%), SP (95.5%) and MG (95.4%) perform best.
-- Finding 9 (severity): Late orders are often very late: of the 6,534 late deliveries, 2,862 (43.8%) arrived 8 or more days after the promised date, and 1,384 (21.2%) more than two weeks late.
-- Finding 10 (estimate padding): Promised delivery dates are padded in every state, by 8.7 to 20.7 days on average. States with more padding tend to have higher on-time rates: the four most-padded states (AC, RO, AP, AM, 19.6–20.7 days) are all 96–97% on time, while the three least-padded (AL, MA, SE, 8.7–10.0 days) have the lowest rates (78.6–84.8%). So the on-time rate reflects how generous the promise is, not only how fast delivery is.


-- 4a) On-time rate overall (delivered orders only)
select
    count(*)                                   as delivered_orders,   -- expect 96,470
    count(*) filter (where not is_late)        as on_time_orders,
    count(*) filter (where is_late)            as late_orders,
    round(100.0 * count(*) filter (where not is_late) / count(*), 1) as on_time_rate_pct
from dbt_dev.fact_orders
where is_delivered;


-- 4b) On-time rate by purchase month (trend window only)
select
    d.year_month,
    count(*)                                   as delivered_orders,
    count(*) filter (where f.is_late)          as late_orders,
    round(100.0 * count(*) filter (where not f.is_late) / count(*), 1) as on_time_rate_pct
from dbt_dev.fact_orders f
join dbt_dev.dim_date d
  on d.date_key = f.purchase_date_key
where f.is_delivered
  and d.in_trend_window
group by d.year_month
order by d.year_month;


-- 4c) On-time rate and delivery time by customer state (delivered orders only)
--     Worst on-time rate first; small states flagged because their rates are less reliable
select
    c.customer_state,
    count(*)                                                          as delivered_orders,
    count(*) filter (where f.is_late)                                 as late_orders,
    round(100.0 * count(*) filter (where not f.is_late) / count(*), 1) as on_time_rate_pct,
    round(avg(f.delivery_days), 1)                                    as avg_delivery_days,
    percentile_cont(0.5) within group (order by f.delivery_days)      as median_delivery_days,
    count(*) < 500                                                    as small_sample
from dbt_dev.fact_orders f
join dbt_dev.dim_customer c
  on c.customer_id = f.customer_id
where f.is_delivered
group by c.customer_state
order by on_time_rate_pct asc;


-- 4d) Days-late distribution (delivered orders)
select
    late_bucket,
    count(*)                                              as delivered_orders,
    round(100.0 * count(*) / sum(count(*)) over (), 1)    as pct_of_delivered
from dbt_dev.fact_orders
where is_delivered
group by late_bucket
order by case late_bucket                                 -- logical order, not alphabetical
            when 'On time' then 0 when '1-3' then 1 when '4-7' then 2
            when '8-14' then 3 else 4 end;


-- 4e) Estimate padding by state: promised days vs actual days (delivered orders)
select
    c.customer_state,
    count(*)                                                   as delivered_orders,
    round(avg(f.estimated_delivery_date - f.purchase_ts::date), 1) as avg_promised_days,
    round(avg(f.delivery_days), 1)                             as avg_actual_days,
    round(avg(-f.days_late), 1)                                as avg_padding_days,   -- promised minus actual
    round(100.0 * count(*) filter (where not f.is_late) / count(*), 1) as on_time_rate_pct
from dbt_dev.fact_orders f
join dbt_dev.dim_customer c on c.customer_id = f.customer_id
where f.is_delivered
group by c.customer_state
order by avg_padding_days desc;