-- Staging model: clean up the raw SSB KPI table.
-- One row per consumer group per month, with proper types and names.

with source as (

    select * from {{ source('raw', 'kpi') }}

),

cleaned as (

    select
        Konsumgrp                                        as consumer_group,
        Tid                                              as period,          -- e.g. '2024M01'
        parse_date('%YM%m', Tid)                         as month_date,      -- 2024-01-01
        cast(substr(Tid, 1, 4) as int64)                 as year,
        cast(substr(Tid, 6, 2) as int64)                 as month,
        safe_cast(KpiIndMnd as float64)                  as cpi_index        -- '.' and '..' (SSB: no data) become NULL
    from source

)

select * from cleaned
