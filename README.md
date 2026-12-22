# E-commerce Customer Experience Analytics: Do Late Deliveries Lead to Bad Reviews?

**Do late deliveries lead to bad reviews, and what is that costing the business?**

🔄 **Status: In progress** (started November 2026)

This project analyzes about 100,000 real orders (2016–2018) from an online marketplace to measure how reliable delivery is, whether late deliveries are associated with worse review scores, and what that may cost the business. It links three things: delivery performance → customer reviews → business impact.

## Project status

| Step | Status |
|---|---|
| Load raw data and profile tables | ✅ |
| Data quality report and metric definitions | ✅ |
| Star schema in PostgreSQL (v1, hand-written SQL) | ✅ |
| Snowflake raw load (4 tables, COPY INTO, row counts reconciled) | ✅ |
| dbt models and tests (PostgreSQL and Snowflake) |  🔄 In progress (PostgreSQL done: 7 models, 23 tests pass; Snowflake next) |
| Exploratory data analysis | 📋 Planned |
| Delivery reliability analysis | 📋 Planned |
| Late delivery vs review scores (statistical testing) | 📋 Planned |
| A/B test design (power analysis) | 📋 Planned |
| Excel impact model | 📋 Planned |
| Power BI dashboard | 📋 Planned |
| Findings memo and recommendation | 📋 Planned |

Only items marked ✅ are finished and verified. Everything else is a plan, not a result.

## Questions this project answers

1. What does the business look like (orders, order value, regions, review scores)?
2. How reliable is delivery compared with the date promised to customers?
3. Are late deliveries associated with worse review scores, and how strongly?
4. If late deliveries fell, how many bad reviews might be avoided, and how much order value is affected?

## Key findings

*Coming soon. Each finding will include a number and will be traceable to a query or notebook in this repo.*

## Data model

Star schema in PostgreSQL (`analytics` schema), built from cleaned staging views.
`fact_orders` has one row per order; dimensions describe the customer and the purchase date.
All 9 automated checks in `sql/03_checks.sql` pass (row counts, unique keys, no orphan keys, order value totals).

Version 2 of the pipeline is built with dbt (`dbt/`): 4 staging views and 3 star-schema tables,
protected by 23 dbt tests (unique and not-null keys, relationships, accepted values, and 5 business-rule
checks ported from v1). `dbt build` passes 30/30, and the output matches v1 with 0 differences
(`sql/04_dbt_vs_v1_checks.sql`).

```mermaid
erDiagram
    DIM_CUSTOMER ||--o{ FACT_ORDERS : "places"
    DIM_DATE ||--o{ FACT_ORDERS : "purchase date"

    DIM_CUSTOMER {
        text customer_id PK
        text customer_unique_id
        text customer_zip_prefix
        text customer_city
        text customer_state
    }

    DIM_DATE {
        int date_key PK
        date full_date
        int year
        int month
        text year_month
        text weekday
        bool is_weekend
        bool in_trend_window
    }

    FACT_ORDERS {
        text order_id PK
        text customer_id FK
        int purchase_date_key FK
        text order_status
        timestamp purchase_ts
        timestamp delivered_ts
        date estimated_delivery_date
        bool is_delivered
        int delivery_days
        int days_late
        bool is_late
        text late_bucket
        int item_count
        numeric order_value
        numeric freight_value
        int review_score
        bool has_review
        bool has_comment
    }
```

## Tools

| Purpose | Tools |
|---|---|
| Database and SQL | PostgreSQL (Docker), DBeaver, Snowflake (raw layer) |
| Data transformation (ELT) | dbt Core (PostgreSQL adapter) |
| Data analysis and statistics | Python (pandas, SciPy), Jupyter |
| Data modeling | Star schema with keys, constraints and checks |
| Business analysis | Excel |
| Dashboard | Power BI |
| Version control | Git, GitHub |

## Repository structure

```text
scripts/      data loading
sql/          profiling, staging, star schema, checks, analysis queries
sql/snowflake/  Snowflake setup, raw load and load checks
dbt/          dbt project: sources, staging views, star-schema marts and tests (version 2 of the SQL pipeline)
notebooks/    EDA and statistics
excel/        late-delivery impact model
docs/         data quality report, metric definitions, findings memo, images
results/      charts
```

## Data

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle: about 100,000 anonymized orders. This project uses 4 of its 9 tables: orders, order items, order reviews and customers. Money values are in Brazilian reais (R$).

The raw data is **not included** in this repo. To reproduce: download the dataset from Kaggle and place the CSV files in `data/raw/`.

## How this is built

I define the questions, metrics and data decisions, and I run and verify every result. I use Claude as an AI assistant for guidance and code review.

## Credits and license

Data © Olist, published on Kaggle under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) (non-commercial use, share-alike). This repository is a non-commercial portfolio project.

**Author:** Rucha Panhale · MS Computer Science, Binghamton University · [LinkedIn](https://www.linkedin.com/in/rucha-panhale/)
