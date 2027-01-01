# Learning log

## 19 Dec 2026 – Snowflake raw load
- Learned: a Snowflake warehouse is compute (billed per second, 60 s minimum), separate from storage; chose X-Small + 60 s auto-suspend; new accounts default to ADAPTIVE warehouses, so set STANDARD explicitly.
- Learned: loading = file format (delimiter, header, quoting) → stage → COPY INTO; quoted fields keep review comments with commas/line breaks intact; ON_ERROR = ABORT_STATEMENT so errors aren't hidden.
- Verified the load by reconciling row counts and content checks with PostgreSQL (all matched); found PostgreSQL raw lost zip leading zeros (23,995 zips start with 0).


## 20 Dec 2026 – dbt part 1: sources and staging models
- Learned: dbt is the T in ELT; a model is just a SELECT, and dbt adds CREATE VIEW/TABLE and the build order; source() points to raw tables, ref() to other models (builds the dependency graph); staging = views.
- Set up dbt Core 1.12.8 + dbt-postgres 1.11.0 (pinned); profiles.yml lives in ~/.dbt with the password from PGPASSWORD; fixed an SSL certificate install error with certifi.
- Rebuilt the 4 staging views as dbt models; all match v1 row for row (EXCEPT = 0 rows), incl. one review per order (98,673) and restored zips (23,995 start with 0).

## 21 Dec 2026 – dbt part 2: star schema models and tests
- Built dim_customer, dim_date and fact_orders as dbt table models using ref(); fact_orders sums items to one row per order BEFORE joining, and LEFT JOINs keep orders with no items or review.
- dbt tables have no PK/FK constraints, so tests replace them: 18 generic tests (unique, not_null, relationships, accepted_values) + 5 singular tests ported from 03_checks.sql. A test returns the bad rows; 0 rows = pass.
- Broke a test on purpose (96470 -> 96471): read FAIL 1, ran the compiled SQL to see the actual value, fixed it. `dbt build` = 30/30 pass; matches v1 with 0 differences.

## 22 Dec 2026 – dbt on Snowflake, lineage and docs
- Ran the same dbt project on Snowflake (`--target snowflake`): 30/30 pass; key numbers identical to PostgreSQL (99,441 orders, 96,470 delivered, R$13,591,643.70).
- Set up key-pair authentication (private key stays on my Mac, public key registered in Snowflake). Debugged "JWT token is invalid": dbt must use the user's LOGIN_NAME (my email), not the user name.
- SQL dialects differ: made dim_date portable with {% if target.type == 'snowflake' %} (generator vs generate_series, dayofweekiso vs isodow). Lineage = build order (ref/source); foreign keys = how tables join, checked by relationships tests.

## 23 Dec 2026 – EDA and delivery reliability
- pandas: read_sql from PostgreSQL, merge (= JOIN), boolean filtering (= WHERE), resample by month, value_counts(normalize=True), describe/quantile; sum of a True/False column = count, mean = rate. Secrets via a gitignored .env file.
- Skewed data: order value median R$86.90 vs mean R$137.75; delivery time median 10 vs mean 12.5 days -> use the median for "typical", sums for totals.
- Delivery KPIs in SQL: on-time rate 93.2% with counts next to every rate; median with percentile_cont; window function sum(count(*)) over (); flagged small states (<500 orders). Found that the on-time rate depends on how padded the promise is.

## 24-25 Dec 2026 – Statistics: late vs on-time reviews
- Ratings are ordinal and J-shaped, so I used Mann-Whitney U (median 1 vs 5; P(on-time higher) = 0.82; rank-biserial 0.64, large). Paired data would need Wilcoxon signed-rank instead. Learned data levels: nominal, ordinal, interval, ratio.
- Two-proportion z-test with 95% CI: bad-review rate 62.4% vs 9.3%, gap 53.2 pts (CI 51.9-54.3), 6.7x. p-value = "could this be luck?"; CI = "how precise?"; effect size = "how big?". Big samples make almost everything significant, so effect size matters most.
- Staircase (dose-response): 9% -> 32% -> 68% -> ~80% bad reviews as delay grows. Robustness: gap holds in all 20 states with >= 50 late orders. Still "associated with", not "causes". Added docs/stats_cheat_sheet.md.

## 25 Dec 2026 – A/B test design and power analysis
- Randomization makes groups alike on average in everything except the change, which is why experiments can show cause; observational data can't. Randomize by customer (customer_unique_id), not order.
- One primary metric (bad-review rate) decided in advance; secondary metrics are reported only; a guardrail (conversion) must not get worse. H0 = no difference, H1 = different (two-sided).
- Power analysis: baseline 12.8%, 159 orders/day, alpha 0.05, power 0.8. A realistic ~0.4-pt effect needs ~138k orders (~2.4 years); 1 pt ~7 months. Halving the MDE ~4x the sample. Pitfalls: peeking, sample ratio mismatch, novelty effect, review delay.

- 26 Dec: Watched Excel basics (conditional formatting, pivots, formulas, lookups); exported an order-level extract and a month x bucket summary CSV; imported into Excel with Power Query so text buckets did not turn into dates.
- 27 Dec: Built Data sheet (bad-review rate, small-sample flag, conditional formatting), Pivot (calculated-field rate, month slicer) and Lookup sheet (SUMIFS, XLOOKUP, INDEX/MATCH, COUNTIFS, data validation); all bucket numbers match SQL and pandas.
- 28 Dec: Built the Model sheet: named assumption cells, impact formulas, What-If Data Table (10/25/50%), Goal Seek (about 39.5% fewer late deliveries for 500 fewer bad reviews a year) and a limitations block.

- 29 Dec: Built the Power BI dashboard in the browser: loaded the star schema, fixed zip code types (leading zeros), set many-to-one single-direction relationships, wrote DAX measures and validated them against SQL (found and fixed a BLANK <= 2 bug), sorted buckets with a calculated column, added trend, state chart and slicers.

- 30-31 Dec: Redesigned the Power BI dashboard: theme and sidebar layout, CALCULATE comparison measures (bad-review rate on time vs late), Azure Maps state map (fixed ambiguous state codes by adding the country), orders vs on-time combo chart, 100% stacked review-score mix, year slicer.