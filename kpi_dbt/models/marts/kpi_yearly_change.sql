-- Mart model: year-on-year change in the consumer price index (= inflation).
-- For each consumer group and month, compare the index with the same month one year earlier.

with kpi as (

    select * from {{ ref('stg_kpi') }}

),

with_last_year as (

    select
        consumer_group,
        month_date,
        year,
        month,
        cpi_index,
        -- LAG looks back 12 rows (= 12 months) within each consumer group
        lag(cpi_index, 12) over (
            partition by consumer_group
            order by month_date
        ) as cpi_index_last_year
    from kpi

)

select
    consumer_group,
    month_date,
    year,
    month,
    cpi_index,
    cpi_index_last_year,
    round(100 * (cpi_index - cpi_index_last_year) / cpi_index_last_year, 1) as yoy_change_pct
from with_last_year
