-- stg_customers.sql
-- One row per customer_id. Restores zip leading zeros; standardizes city and state.
-- Same logic as v1 staging.customers (sql/01_staging.sql).

select
    customer_id,                                                   -- one per order
    customer_unique_id,                                            -- the real person
    lpad(customer_zip_code_prefix::text, 5, '0') as customer_zip_prefix,  -- 1310 -> 01310
    lower(trim(customer_city))                   as customer_city,        -- "Sao Paulo " -> "sao paulo"
    upper(trim(customer_state))                  as customer_state        -- "sp" -> "SP"
from {{ source('raw', 'customers') }}