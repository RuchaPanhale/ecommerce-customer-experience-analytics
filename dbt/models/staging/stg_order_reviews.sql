-- stg_order_reviews.sql
-- One review per order: if an order has 2-3 reviews, keep the most recent.
-- Same logic as v1 staging.order_reviews (sql/01_staging.sql).

with ranked as (
    select
        order_id,
        review_id,
        review_score,
        review_creation_date::timestamp     as review_created_ts,   -- text -> timestamp
        review_answer_timestamp::timestamp  as review_answered_ts,
        review_comment_message is not null  as has_comment,         -- true if any text written
        row_number() over (
            partition by order_id                                    -- restart count per order
            order by review_answer_timestamp::timestamp desc,        -- newest answer first
                     review_creation_date::timestamp desc,           -- tie-break 1
                     review_id                                       -- tie-break 2
        ) as rn
    from {{ source('raw', 'order_reviews') }}
)

select
    order_id,
    review_id,
    review_score,
    review_created_ts,
    review_answered_ts,
    has_comment
from ranked
where rn = 1                                                         -- keep one per order