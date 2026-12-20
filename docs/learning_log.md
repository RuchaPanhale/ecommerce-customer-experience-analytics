# Learning log

## 19 Dec 2026 – Snowflake raw load
- Learned: a Snowflake warehouse is compute (billed per second, 60 s minimum), separate from storage; chose X-Small + 60 s auto-suspend; new accounts default to ADAPTIVE warehouses, so set STANDARD explicitly.
- Learned: loading = file format (delimiter, header, quoting) → stage → COPY INTO; quoted fields keep review comments with commas/line breaks intact; ON_ERROR = ABORT_STATEMENT so errors aren't hidden.
- Verified the load by reconciling row counts and content checks with PostgreSQL (all matched); found PostgreSQL raw lost zip leading zeros (23,995 zips start with 0).