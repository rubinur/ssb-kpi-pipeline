-- Singular test: fails if any consumer group has more than one row for the same month.
select
    consumer_group,
    month_date,
    count(*) as n_rows
from {{ ref('kpi_yearly_change') }}
group by consumer_group, month_date
having count(*) > 1
