-- 03_checks.sql
-- Purpose: automated checks on the star schema. Every row must show passed = true.
-- Metric definitions: see docs/metric_definitions.md

SELECT
    check_name,
    expected,
    actual,
    expected = actual AS passed
FROM (
    -- 1. One fact row per raw order
    SELECT 1 AS n, 'fact_orders rows = raw.orders rows' AS check_name,
           (SELECT COUNT(*) FROM raw.orders)::numeric          AS expected,
           (SELECT COUNT(*) FROM analytics.fact_orders)::numeric AS actual
    UNION ALL
    -- 2. Exactly one row per order (no duplicates)
    SELECT 2, 'fact_orders: one row per order_id',
           (SELECT COUNT(*) FROM analytics.fact_orders),
           (SELECT COUNT(DISTINCT order_id) FROM analytics.fact_orders)
    UNION ALL
    -- 3. Order value total matches raw item prices
    SELECT 3, 'sum(order_value) = sum(raw item price)',
           (SELECT ROUND(SUM(price)::numeric, 2) FROM raw.order_items),
           (SELECT SUM(order_value) FROM analytics.fact_orders)
    UNION ALL
    -- 4. Delivered count matches profiling: 96,478 'delivered' minus 8 with no date
    SELECT 4, 'delivered orders = 96,470 (from profiling)',
           96470,
           (SELECT COUNT(*) FROM analytics.fact_orders WHERE is_delivered)
    UNION ALL
    -- 5. Reviewed orders match distinct orders in raw reviews
    SELECT 5, 'orders with a review = distinct reviewed orders',
           (SELECT COUNT(DISTINCT order_id) FROM raw.order_reviews),
           (SELECT COUNT(*) FROM analytics.fact_orders WHERE has_review)
    UNION ALL
    -- 6. Every delivered order has a late_bucket
    SELECT 6, 'every delivered order has a late_bucket',
           (SELECT COUNT(*) FROM analytics.fact_orders WHERE is_delivered),
           (SELECT COUNT(late_bucket) FROM analytics.fact_orders)
    UNION ALL
    -- 7. No orphan customers
    SELECT 7, 'no fact rows without a dim_customer row',
           0,
           (SELECT COUNT(*) FROM analytics.fact_orders f
            LEFT JOIN analytics.dim_customer c ON c.customer_id = f.customer_id
            WHERE c.customer_id IS NULL)
    UNION ALL
    -- 8. No orphan dates
    SELECT 8, 'no fact rows without a dim_date row',
           0,
           (SELECT COUNT(*) FROM analytics.fact_orders f
            LEFT JOIN analytics.dim_date d ON d.date_key = f.purchase_date_key
            WHERE d.date_key IS NULL)
    UNION ALL
    -- 9. dim_customer has one row per raw customer
    SELECT 9, 'dim_customer rows = raw.customers rows',
           (SELECT COUNT(*) FROM raw.customers),
           (SELECT COUNT(*) FROM analytics.dim_customer)
) checks
ORDER BY n;