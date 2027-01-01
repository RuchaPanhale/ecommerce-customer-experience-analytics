# E-commerce Customer Experience Analytics: Do Late Deliveries Lead to Bad Reviews?

**Do late deliveries lead to bad reviews, and what is that costing the business?**

This project analyzes about 100,000 real orders (2016–2018) from an online marketplace to measure how reliable delivery is, whether late deliveries are associated with worse review scores, and what that may cost the business. It links three things: delivery performance → customer reviews → business impact.

## Project status

| Step | Status |
|---|---|
| Load raw data and profile tables | ✅ |
| Data quality report and metric definitions | ✅ |
| Star schema in PostgreSQL (v1, hand-written SQL) | ✅ |
| Snowflake raw load (4 tables, COPY INTO, row counts reconciled) | ✅ |
| dbt models and tests (PostgreSQL and Snowflake) | ✅ |
| Exploratory data analysis | ✅ |
| Delivery reliability analysis | ✅ |
| Late delivery vs review scores (statistical testing) | ✅ |
| A/B test design (power analysis) | ✅ Design only |
| Excel impact model | ✅ |
| Power BI dashboard | ✅ |
| Findings memo and recommendation | In progress |

Only items marked ✅ are finished and verified. Everything else is a plan, not a result.

## Questions this project answers

1. What does the business look like (orders, order value, regions, review scores)?
2. How reliable is delivery compared with the date promised to customers?
3. Are late deliveries associated with worse review scores, and how strongly?
4. If late deliveries fell, how many bad reviews might be avoided, and how much order value is affected?

## Key findings

**Main finding: late delivery vs reviews** (`notebooks/02_statistics.ipynb`):

Late delivery is strongly **associated with** bad reviews. Among 95,824 delivered orders with a review, late orders had a 62.4% bad-review rate (score 1–2) vs 9.3% for on-time orders: a gap of 53.2 percentage points (95% CI 51.9 to 54.3), or 6.7× higher (two-proportion z-test, p < 0.001). The median score is 1 for late orders vs 5 for on-time orders (Mann-Whitney U, rank-biserial effect size 0.64, large).

- **The longer the delay, the worse the reviews:** the bad-review rate is 32.1% at 1–3 days late, 67.7% at 4–7 days, and about 80% at 8+ days.
- **It holds within every state** with at least 50 late orders (20 states): late orders had 42.7 to 62.4 points more bad reviews.
- **Limitation:** this is observational data, so it shows association, not cause. Product type or seller could affect both lateness and reviews; an A/B test design to test this is described below.

![Days-late staircase: bad-review rate and average score by days late](results/05_days_late_staircase.png)

**Delivery reliability** (`notebooks/01_eda.ipynb`, `sql/q1_delivery.sql`):

1. **93.2% of delivered orders arrive on time.** Of 96,470 delivered orders, 6,534 (6.8%) arrived after the promised date, and 43.8% of those were 8 or more days late.
2. **Reliability varies by region.** Among states with at least 500 delivered orders, on-time rates range from 82.6% (MA) to 96.0% (PR). RJ, the second-largest market, has the second-highest number of late orders (1,495 of 12,350, 87.9% on time), after SP (1,820 of 40,494).
3. **Promised dates are heavily padded.** Every state's promise is 8.7 to 20.7 days longer than actual delivery on average; states with the most padding have the highest on-time rates, so the on-time rate partly reflects how cautious the promise is.

**Proposed A/B test (design only, not run)** (`notebooks/03_ab_test_design.ipynb`):

Because the findings above are observational, the notebook designs an experiment to test whether a more cautious delivery promise reduces bad reviews: customers (`customer_unique_id`) are randomized 50/50 to today's estimated date or one about 3 days later; the primary metric is the bad-review rate, with conversion as a guardrail. A power analysis (baseline 12.8%, about 159 eligible orders per day, alpha 0.05, power 0.8) shows that detecting the realistic effect of about 0.4-0.5 percentage points would take roughly 2.4 years, so the test should target high-lateness regions where the effect per order is larger.

**Business impact (Excel)** (`excel/late_delivery_impact.xlsx`):

Based on 2017 volume (2,384 late orders), cutting late deliveries by 10% / 25% / 50% is estimated to avoid about 127 / 317 / 634 bad reviews a year, with R$35.6k / R$89.0k / R$178.1k of orders arriving on time instead of late. This is an estimate from observational data, not a forecast; assumptions and limitations are listed in the Model sheet.

**Dashboard (Power BI):**

![Power BI dashboard](docs/images/powerbi_dashboard.png)

Built in the Power BI service (browser) on the dbt star schema (fact_orders, dim_customer, dim_date): Power Query type checks, many-to-one relationships, DAX measures validated against SQL (including a fix for blank review scores), a Brazil state map with tooltips, an orders vs on-time combo chart, a review-score mix, and slicers for state, year and month.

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
        date year_month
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

## ELT pipeline

Raw CSVs are loaded as-is into the warehouse, then transformed inside it with dbt (ELT).
The same dbt project runs on PostgreSQL (local development) and Snowflake (cloud).

```mermaid
flowchart LR
    A[Kaggle CSVs] -->|scripts/load_raw.py| B[(PostgreSQL raw)]
    A -->|COPY INTO| C[(Snowflake RAW)]
    B --> D[dbt staging views<br/>stg_*]
    C --> D
    D --> E[dbt marts<br/>dim_customer, dim_date, fact_orders]
    E --> F[23 dbt tests]
    E --> G[Analysis: SQL, pandas, Excel, Power BI]
```

dbt lineage (models only):

![dbt lineage graph](docs/images/dbt_lineage.png)

| Check | PostgreSQL | Snowflake |
|---|---:|---:|
| `dbt build` (7 models + 23 tests) | 30/30 pass | 30/30 pass |
| Orders / delivered / with a review | 99,441 / 96,470 / 98,673 | 99,441 / 96,470 / 98,673 |
| Total order value | R$13,591,643.70 | R$13,591,643.70 |

Evidence: `sql/04_dbt_vs_v1_checks.sql` (dbt vs hand-written v1) and `sql/snowflake/02_dbt_checks.sql` (Snowflake vs PostgreSQL).

### How to run

1. Download the Olist dataset from Kaggle into `data/raw/`.
2. Start PostgreSQL (Docker, port 5434) and load raw data: `python scripts/load_raw.py`.
3. For Snowflake: run `sql/snowflake/00_setup_and_load.sql` in Snowsight.
4. Install packages: `pip install -r requirements.txt`.
5. Create `~/.dbt/profiles.yml` with a `dev` (PostgreSQL) and a `snowflake` target. Passwords and key passphrases come from environment variables (`PGPASSWORD`, `SNOWFLAKE_PRIVATE_KEY_PASSPHRASE`); Snowflake uses key-pair authentication. Nothing secret is stored in this repo.
6. From `dbt/`: `dbt build` (PostgreSQL) or `dbt build --target snowflake`.

## Tools

| Purpose | Tools |
|---|---|
| Database and SQL | PostgreSQL (Docker), DBeaver, Snowflake |
| Data transformation (ELT) | dbt Core (PostgreSQL and Snowflake adapters) |
| Data analysis and statistics | Python (pandas, SciPy, statsmodels, matplotlib), Jupyter |
| Data modeling | Star schema with keys, constraints, checks and dbt tests |
| Business analysis | Excel (Power Query, pivot tables, XLOOKUP, SUMIFS, What-If analysis) |
| Dashboard | Power BI (Power Query, DAX measures, star-schema relationships) |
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
