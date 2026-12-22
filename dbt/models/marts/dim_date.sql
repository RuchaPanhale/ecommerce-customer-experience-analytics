-- dim_date.sql
-- Calendar dimension: one row per day, 2016-09-01 to 2018-12-31 (852 days).
-- Same logic as v1 analytics.dim_date (sql/02_star_schema.sql).
-- Note: generate_series and isodow are PostgreSQL-only; made portable for Snowflake on Day 4.

select
    to_char(d, 'YYYYMMDD')::integer                    as date_key,        -- 20170315 (fact_orders joins on this)
    d::date                                            as full_date,
    extract(year  from d)::smallint                    as year,
    extract(month from d)::smallint                    as month,
    to_char(d, 'Mon')                                  as month_name,      -- Jan, Feb, ...
    to_char(d, 'YYYY-MM')                              as year_month,      -- 2017-03
    to_char(d, 'Dy')                                   as weekday,         -- Mon, Tue, ...
    extract(isodow from d) in (6, 7)                   as is_weekend,      -- ISO: 6 = Sat, 7 = Sun
    (d >= date '2017-01-01' and d < date '2018-09-01') as in_trend_window  -- 20 full months
from generate_series(date '2016-09-01', date '2018-12-31', interval '1 day') as d