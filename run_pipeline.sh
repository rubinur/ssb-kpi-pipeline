#!/usr/bin/env bash
# Run the whole SSB KPI pipeline with one command:
#   extract (SSB API) -> load (BigQuery raw.kpi) -> transform + test (dbt build)
#
# Usage (from the repo folder, with the dataeng environment active):
#   bash run_pipeline.sh

set -euo pipefail          # stop at the first error
cd "$(dirname "$0")"       # always run from the repo folder

echo "== 1/3 Extract: downloading KPI data from SSB =="
python extract/fetch_kpi.py

echo "== 2/3 Load: loading CSV into BigQuery (raw.kpi) =="
python load/load_kpi.py

echo "== 3/3 Transform: building and testing dbt models =="
cd kpi_dbt
dbt build

echo "== Done: pipeline finished successfully =="
