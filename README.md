# SSB KPI pipeline

An end-to-end **ELT data pipeline** that turns Statistics Norway's (SSB) consumer price index into ready-to-use inflation figures, using Python, Google BigQuery and dbt.

```mermaid
flowchart LR
    A["SSB open API<br/>table 03013"] -->|"Python<br/>extract/fetch_kpi.py"| B["data/kpi_raw.csv"]
    B -->|"Python<br/>load/load_kpi.py"| C[("BigQuery<br/>raw.kpi")]
    C -->|"dbt view"| D[("analytics.stg_kpi<br/>cleaned")]
    D -->|"dbt table"| E[("analytics.kpi_yearly_change<br/>12-month inflation")]
```

## What it does

| Step | Tool | Details |
|---|---|---|
| **Extract** | Python, `requests` | Downloads the monthly CPI (2015 = 100) for all consumer groups from the SSB PxWebApi v2, Jan 2015 – Dec 2025, in long format (one row per group per month, 44,748 rows). |
| **Load** | Python, `google-cloud-bigquery` | Loads the CSV into `raw.kpi` with an explicit schema. `WRITE_TRUNCATE` makes reruns safe (no duplicates). |
| **Transform** | dbt, SQL | `stg_kpi` (view): English column names, `2024M01` → real date, text → numbers, SSB's `.`/`..` (no data) → NULL.<br>`kpi_yearly_change` (table): 12-month change per group with the window function `LAG(cpi_index, 12)`. |
| **Test** | dbt tests | `not_null` checks on keys in both models, plus a custom test that each group has only one row per month. 7/7 pass. |

## Validation

The output was checked against SSB's officially published 12-month CPI change. All twelve months of 2025 match to one decimal (e.g. December 2025: **3.2 %**).

```sql
select month_date, cpi_index, yoy_change_pct
from `rubinur-dataeg.analytics.kpi_yearly_change`
where consumer_group = 'TOTAL'
order by month_date desc
limit 12
```

## Lineage

![dbt lineage graph](docs/lineage.png)

## Run it

Prerequisites: Python 3.11, a Google Cloud project with BigQuery (the free sandbox is enough), and the Google Cloud CLI.

```bash
# one-time setup
pip install -r requirements.txt
gcloud auth application-default login
cd kpi_dbt && dbt debug && cd ..      # needs ~/.dbt/profiles.yml (BigQuery, oauth, EU)

# run the whole pipeline
bash run_pipeline.sh
```

## Project structure

```
extract/fetch_kpi.py        # SSB API -> data/kpi_raw.csv
load/load_kpi.py            # CSV -> BigQuery raw.kpi
kpi_dbt/
  models/staging/           # sources.yml, stg_kpi.sql (+ tests)
  models/marts/             # kpi_yearly_change.sql (+ tests)
  tests/                    # custom data test
run_pipeline.sh             # runs extract -> load -> dbt build
PROJECT_NOTES.md            # my step-by-step learning notes
```

## Notes

- SSB table 03013 uses 2015 = 100 and ends in December 2025; SSB's newer tables use 2025 = 100. A base change rescales the index level but leaves percentage changes the same.
- Built as a learning project to practise a modern data stack: Python, SQL, BigQuery, dbt, Git.
