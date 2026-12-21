# Project Overview

A plain-language guide to this project: what it is, why it exists, the data, the tools,
what has been done, and what comes next. Last updated: 20 Dec 2026.

---

## 1. The project in 30 seconds

Olist is a Brazilian online marketplace. Customers buy products, small sellers ship them,
and after delivery the customer leaves a review from 1 to 5 stars. Olist shows every
customer a promised delivery date.

**Business question:** When an order arrives later than promised, is the customer more likely
to leave a bad review, and how much business is affected?

**One-sentence summary:** I took about 100,000 real marketplace orders, checked and documented
their quality, modeled them into an analysis-ready star schema in PostgreSQL and Snowflake,
and I am measuring how late deliveries relate to review scores and what that is worth to
the business.

Wording rule: late delivery is "linked to" or "associated with" bad reviews, never "causes".

---

## 2. Why this project exists

**For the business:** bad reviews hurt a marketplace (fewer sales for low-rated sellers,
customers who do not return). If late deliveries are strongly linked to bad reviews, the
company has a reason to invest in logistics or more honest delivery promises.

**For me:** it shows the full data analyst workflow on real data.

| Analyst job task | Where it happens in this project |
|---|---|
| Load data from files into a database | `scripts/load_raw.py`, Snowflake COPY INTO |
| Check data quality before trusting it | Profiling, data quality report, reconciliation checks |
| Define metrics precisely | `docs/metric_definitions.md` |
| Model data for analysis | Staging, then a star schema |
| Use tools from job descriptions | Snowflake, dbt, Power BI, Excel, Python |
| Analyze and test statistically | SQL KPIs, pandas EDA, Mann-Whitney, confidence intervals |
| Explain results to non-technical people | Dashboard, findings memo, 5-minute walkthrough |

---

## 3. The questions

1. What does the business look like (orders, order value, regions, review scores)?
2. How reliable is delivery compared with the promised date?
3. Are late deliveries associated with worse review scores, and how strongly?
4. If late deliveries fell, how many bad reviews might be avoided, and how much order value is affected?

---

## 4. The data

Olist Brazilian E-Commerce Public Dataset (Kaggle, CC BY-NC-SA 4.0): about 100,000 orders,
2016-2018, 9 CSV files. Money is in Brazilian reais (R$).

**Only 4 files are used**, because the question is delivery -> review -> money:

| The question needs | Comes from |
|---|---|
| Promised date and actual delivery date | orders |
| Review score | order_reviews |
| Money (order value) | order_items |
| Customer region | customers |

Products, sellers, payments, geolocation and category translation are out of scope.

### orders (99,441 rows, one per order) - the central table

| Column | Meaning |
|---|---|
| order_id | Unique order ID (key) |
| customer_id | Links to customers |
| order_status | delivered, shipped, canceled, unavailable, invoiced, processing, created, approved |
| order_purchase_timestamp | When the customer bought |
| order_approved_at | When payment was approved |
| order_delivered_carrier_date | When the seller handed it to the delivery company |
| order_delivered_customer_date | When it actually arrived (key for "late") |
| order_estimated_delivery_date | Date promised to the customer (key for "late") |

### order_reviews (99,224 rows, one per review)

| Column | Meaning |
|---|---|
| review_id | Review ID (not unique: a data quality issue) |
| order_id | Which order the review is about |
| review_score | 1-5 stars (the outcome studied) |
| review_comment_title, review_comment_message | Optional written text, often empty |
| review_creation_date, review_answer_timestamp | When the survey was sent and answered |

Some orders have 2-3 reviews; the project keeps one per order (the most recent).

### order_items (112,650 rows, one per item in an order)

| Column | Meaning |
|---|---|
| order_id + order_item_id | Together form the key |
| product_id, seller_id | What was bought and from whom (not analyzed) |
| shipping_limit_date | Seller's shipping deadline |
| price | Item price in R$ (summed to get order value) |
| freight_value | Shipping cost in R$ |

### customers (99,441 rows, one per order's customer record)

| Column | Meaning |
|---|---|
| customer_id | A new ID for every order, not one per person |
| customer_unique_id | The real person (96,096 people) |
| customer_zip_code_prefix | First 5 digits of the zip; can start with 0 |
| customer_city, customer_state | Location; state is used for regional analysis |

### How the tables connect

```
customers --(customer_id)--> orders <--(order_id)-- order_items   (many items per order)
                               ^
                               +--(order_id)-- order_reviews      (usually 1 per order)
```

---

## 5. Key concepts

**Database -> schema -> table:** a database is the whole container, a schema is a group of
related tables, a table is rows and columns.

**Layers:**

| Layer | Contents | Rule |
|---|---|---|
| raw | CSVs loaded exactly as they are, mistakes included | Never edited; proof of what the source said |
| staging | One cleaned version of each raw table | Types fixed, duplicates resolved, values standardized |
| analytics | Star schema built for analysis | What analysis, Excel and Power BI read |

**Star schema:** one fact table (events to measure) plus dimension tables (descriptions to
filter or group by).
- `fact_orders`: one row per order with is_delivered, delivery_days, days_late, is_late,
  late_bucket, item_count, order_value, freight_value, review_score, has_review, has_comment
- `dim_customer`: who and where
- `dim_date`: one row per calendar day (year, month, weekday, in_trend_window)

**Data warehouse:** a database built for analysis (large scans, sums, averages) that brings
together data from many systems. **Cloud data warehouse:** runs on a provider's servers,
pay for what you use, nothing to install. **Snowflake** separates storage (tables) from
compute (virtual warehouses that run queries and bill per second while running).

**ELT:** Extract -> Load raw data into the warehouse -> Transform it there with SQL (dbt).

---

## 6. Tools and how they connect

```
Kaggle CSVs (data/raw/, never on GitHub)
  |-- load_raw.py --> PostgreSQL in Docker (raw -> staging -> analytics)  <-- DBeaver
  |-- Snowsight upload + COPY INTO --> Snowflake RAW --> (dbt) --> ANALYTICS
VS Code: editing files | Git/GitHub: version history and portfolio
```

| Tool | Purpose in this project |
|---|---|
| Git, GitHub | Version control and portfolio; .gitignore keeps data and secrets out |
| Docker | Runs PostgreSQL in a container (localhost:5434, database ecommerce) |
| PostgreSQL | Local development database; version 1 of the pipeline |
| Python venv, requirements.txt | Reproducible Python packages |
| scripts/load_raw.py | Loads the CSVs into PostgreSQL raw with pandas |
| DBeaver | SQL workspace for PostgreSQL |
| VS Code | Editing SQL, Markdown, README; running git |
| Snowflake (Snowsight) | Cloud warehouse; raw layer loaded, dbt runs here on Day 4 |
| dbt Core (next) | Builds and tests staging and star schema models on both warehouses |

---

## 7. What has been done

| Stage | File | What and why |
|---|---|---|
| Setup | repo, .gitignore, Docker, DBeaver, venv | Reproducible workspace |
| Load to PostgreSQL | scripts/load_raw.py | CSVs into raw; pandas guessed types (dates as text, zip as number, money as float) |
| Profiling | sql/00_profile.sql (19 queries) | Uniqueness, nulls, statuses, date ranges, duplicates, distributions before cleaning |
| Data quality report | docs/data_quality_report.md | Each issue with a count and a decision |
| Metric definitions | docs/metric_definitions.md | Exact meaning of delivered, late, days late, buckets, order value, bad/good review |
| Staging views | sql/01_staging.sql | Types fixed, one review per order (ROW_NUMBER), zip zeros restored (LPAD), money as numeric(10,2) |
| Star schema | sql/02_star_schema.sql | dim_date (852 days), dim_customer (99,441), fact_orders (99,441) with keys and constraints |
| Checks | sql/03_checks.sql | 9 automated checks, all pass (incl. order value total R$13,591,643.70, 96,470 delivered orders) |
| Exports | data/processed/ (gitignored) | The 3 analytics tables as CSV |
| Snowflake raw load | sql/snowflake/00_setup_and_load.sql | Standard X-Small warehouse, file format, stage, typed RAW tables, COPY INTO |
| Snowflake checks | sql/snowflake/01_raw_checks.sql | 10 reconciliation checks, all match PostgreSQL |

---

## 8. What comes next

| Day | Work | Why |
|---|---|---|
| 2 | dbt part 1: install, sources, staging models on PostgreSQL | Rebuild staging as organized, tested code |
| 3 | dbt part 2: star schema models and tests | Star schema built and tested automatically |
| 4 | dbt on Snowflake, lineage graph | Same pipeline in the cloud: full ELT |
| 5 | EDA (pandas) and delivery reliability (SQL) | Answers questions 1 and 2 |
| 6 | Late vs on-time statistics | Answers question 3, with effect sizes and confidence intervals |
| 7 | A/B test design with power analysis | How a company could test cause and effect (design only, no results) |
| 8 | Excel impact model | Answers question 4 in R$ with What-If scenarios |
| 9 | Power BI dashboard | One page for a manager |
| 10 | Findings memo, README, 5-minute walkthrough | Communicating the result |

Hand-written SQL (files 00-03) stays as version 1; dbt is version 2.