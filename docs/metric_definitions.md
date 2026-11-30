# Metric Definitions

These definitions are used in every SQL file, notebook, Excel model and dashboard in this project.
Money values are in Brazilian reais (R$).

## Metrics

| Metric | Definition |
|---|---|
| Delivered order | `order_status = 'delivered'` and `order_delivered_customer_date` is not null |
| On time | Delivered date (date part) on or before the estimated delivery date |
| Late | Delivered date (date part) after the estimated delivery date |
| Days late | Delivered date minus estimated date, in whole days; 0 or less means on time |
| Days-late bucket | On time; 1-3; 4-7; 8-14; 15+ days late |
| Delivery time | Delivered date minus purchase date, in days |
| Order value | Sum of item price for the order (R$); freight reported separately |
| Freight value | Sum of item freight_value for the order (R$) |
| Bad review | review_score of 1 or 2 |
| Good review | review_score of 4 or 5 |
| On-time rate | On-time delivered orders / all delivered orders |
| Bad-review rate | Orders with a bad review / orders with a review |

## Data rules (from the data quality report)

| Rule | Decision |
|---|---|
| Delivery metrics | Only delivered orders (definition above). 8 "delivered" orders with no date and 6 "canceled" orders with a date are excluded. |
| One review per order | Orders with more than one review keep only the most recent review. |
| Orders with no review | Excluded from review metrics; kept for delivery metrics. |
| Trend window | Monthly trend charts use Jan 2017 - Aug 2018 (20 full months). Other analyses use all delivered orders. |
| Customer key | `customer_id` is one per order; `customer_unique_id` is the real person. |