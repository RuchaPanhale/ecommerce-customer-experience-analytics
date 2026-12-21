# Learning log

## 19 Dec 2026 – Snowflake raw load
- Learned: a Snowflake warehouse is compute (billed per second, 60 s minimum), separate from storage; chose X-Small + 60 s auto-suspend; new accounts default to ADAPTIVE warehouses, so set STANDARD explicitly.
- Learned: loading = file format (delimiter, header, quoting) → stage → COPY INTO; quoted fields keep review comments with commas/line breaks intact; ON_ERROR = ABORT_STATEMENT so errors aren't hidden.
- Verified the load by reconciling row counts and content checks with PostgreSQL (all matched); found PostgreSQL raw lost zip leading zeros (23,995 zips start with 0).


## 20 Dec 2026 – dbt part 1: sources and staging models
- Learned: dbt is the T in ELT; a model is just a SELECT, and dbt adds CREATE VIEW/TABLE and the build order; source() points to raw tables, ref() to other models (builds the dependency graph); staging = views.
- Set up dbt Core 1.12.8 + dbt-postgres 1.11.0 (pinned); profiles.yml lives in ~/.dbt with the password from PGPASSWORD; fixed an SSL certificate install error with certifi.
- Rebuilt the 4 staging views as dbt models; all match v1 row for row (EXCEPT = 0 rows), incl. one review per order (98,673) and restored zips (23,995 start with 0).