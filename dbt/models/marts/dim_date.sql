-- dim_date.sql
-- Calendar dimension: one row per day, 2016-09-01 to 2018-12-31 (852 days).
-- Works on PostgreSQL and Snowflake: dbt picks the right SQL using target.type.

with days as (

{% if target.type == 'snowflake' %}
    -- Snowflake: make 1,000 numbered rows (0, 1, 2...), add that many days to the start date
    select dateadd(day, row_number() over (order by seq4()) - 1, date '2016-09-01') as d
    from table(generator(rowcount => 1000))
{% else %}
    -- PostgreSQL: one row per day
    select d::date as d
    from generate_series(date '2016-09-01', date '2018-12-31', interval '1 day') as d
{% endif %}

)

select
    to_char(d, 'YYYYMMDD')::integer                    as date_key,        -- 20170315
    d                                                  as full_date,
    extract(year  from d)::smallint                    as year,
    extract(month from d)::smallint                    as month,
    initcap(to_char(d, 'MON'))                         as month_name,      -- Jan, Feb, ... (same case on both)
    to_char(d, 'YYYY-MM')                              as year_month,      -- 2017-03
    initcap(to_char(d, 'DY'))                          as weekday,         -- Mon, Tue, ...
{% if target.type == 'snowflake' %}
    dayofweekiso(d) in (6, 7)                          as is_weekend,      -- 6 = Sat, 7 = Sun
{% else %}
    extract(isodow from d) in (6, 7)                   as is_weekend,
{% endif %}
    (d >= date '2017-01-01' and d < date '2018-09-01') as in_trend_window  -- 20 full months
from days
where d <= date '2018-12-31'                           -- Snowflake made 1,000 days; keep only up to the end date