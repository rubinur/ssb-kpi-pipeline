# 📊 SSB KPI Pipeline — Project Notes

> My learning log for building an end-to-end data pipeline:
> **SSB API → Python → BigQuery → dbt → GitHub**
>
> *Started 22 December 2026 · Rubinur Khatun*

💡 *Tip: in VS Code press `Cmd+Shift+V` to view this file nicely formatted.*

---

## 🗂️ Project card

| What | Value |
|---|---|
| **GitHub repository** | [github.com/rubinur/ssb-kpi-pipeline](https://github.com/rubinur/ssb-kpi-pipeline) |
| **Folder on my Mac** | `~/github-projects/ssb-kpi-pipeline` |
| **Python environment** | `dataeng` (Python 3.11) — activate with `conda activate dataeng` |
| **Google Cloud project name** | `rubinur-dataeg` |
| **Google Cloud project ID** | `rubinur-dataeg` |
| **Google Cloud project number** | `77480297874` |
| **Billing** | none — **sandbox mode, free** (checked 23 Dec 2026) |
| **BigQuery console** | [console.cloud.google.com/bigquery](https://console.cloud.google.com/bigquery) |
| **BigQuery dataset (raw data)** | `raw` · location `EU` |
| **Data source** | SSB StatBank API, table **03013** (consumer price index, KPI), licence CC BY 4.0 |

---

## 🧭 The pipeline at a glance

```
 ┌────────────┐    ┌──────────────┐    ┌──────────────┐    ┌──────────────┐
 │  SSB API   │ ─► │   Python     │ ─► │   BigQuery   │ ─► │     dbt      │
 │ (open data)│    │  EXTRACT     │    │    LOAD      │    │  TRANSFORM   │
 └────────────┘    └──────────────┘    └──────────────┘    └──────────────┘
                     fetch_kpi.py        raw.kpi table       clean tables,
                                                             tests, docs
            everything version-controlled in Git → GitHub
```

**ELT** = *Extract, Load, Transform*: get the raw data, store it as-is in a warehouse, then clean and model it there with SQL.

---

## ✅ Progress

- [x] **Stage 0 — Setup:** Git, GitHub repo, Python environment, tools
- [x] **Stage 1 — Extract:** Python script fetches KPI data from the SSB API
- [x] **Stage 2 — Load:** data into BigQuery with `load/load_kpi.py` (44,748 rows) ✅
- [x] **Stage 3 — Transform:** dbt staging view + mart table, 7/7 checks passing ✅ (25 Dec 2026)
- [x] **Stage 4 — Finish:** README with diagram, `run_pipeline.sh`, `requirements.txt` ✅ (27 Dec 2026)

---

## 🛠️ Stage 0 — Setup

### 1. Git: check and configure
```bash
git --version                                   # → git version 2.39.2 (Apple Git-143)
git config --global user.name "Rubinur Khatun"
git config --global user.email "rubi.khatun35@gmail.com"
git config --global init.defaultBranch main
git config --global --list                      # check
```
**Why:** Git stamps every saved change (commit) with my name and email.

### 2. GitHub repository
- Created **`ssb-kpi-pipeline`** on github.com (Public, `.gitignore` = Python).
- Cloned in VS Code: `Cmd+Shift+P` → **Git: Clone** → **Clone from GitHub** → saved into `~/github-projects/`.

### 3. First commit: README
- Created `README.md`, then in **Source Control** (`Ctrl+Shift+G`): message → **✓ Commit** → **Sync Changes**.

> 🔁 **The Git cycle** — repeat after every step:
> **change files → commit (save a snapshot) → push/sync (upload to GitHub)**
>
> Terminal version:
> ```bash
> git add .
> git commit -m "Describe what changed"
> git push
> ```

### 4. Python environment
```bash
conda create -n dataeng python=3.11 -y
conda activate dataeng
pip install requests pandas google-cloud-bigquery dbt-bigquery
pip install "dbt-core~=1.12.0"                  # use the stable dbt, not the beta
```
| Package | What it does |
|---|---|
| `requests` | talks to web APIs |
| `pandas` | works with tables of data |
| `google-cloud-bigquery` | loads data into BigQuery from Python |
| `dbt-bigquery` | dbt + its BigQuery connector, for SQL transformations |

Then in VS Code: `Cmd+Shift+P` → **Python: Select Interpreter** → **dataeng**.

---

## 📥 Stage 1 — Extract

### 1. Keep data out of Git
Added this line at the bottom of `.gitignore`:
```
data/
```
**Why:** code goes in Git, data does not — it can be large, changes every run, and can always be re-created by running the script.

### 2. The script: `extract/fetch_kpi.py`
Downloads the consumer price index from SSB and saves `data/kpi_raw.csv`.

**The API query, explained:**

| URL part | Meaning |
|---|---|
| `tables/03013/data` | table 03013 = consumer price index |
| `lang=en` | English labels |
| `valueCodes[Konsumgrp]=*` | all consumption groups (and subgroups) |
| `valueCodes[ContentsCode]=KpiIndMnd` | monthly index value (2015 = 100) |
| `valueCodes[Tid]=from(2015M01)` | from January 2015 |
| `stub=Konsumgrp,Tid` | one row per group and month (**long format**) |
| `heading=ContentsCode` | the index value as the column |
| `outputFormat=csv` | send back a CSV file |

**Good-practice ideas in the script:**
- `response.raise_for_status()` → **fail loudly**: stop with a clear error instead of saving nothing.
- `if __name__ == "__main__":` → the code runs when started directly and can be reused by other scripts.

### 3. Run and check
```bash
python extract/fetch_kpi.py
head -5 data/kpi_raw.csv
wc -l data/kpi_raw.csv          # → 44,749 rows
```

### 💡 Wide vs long data
- **Wide** (first try): one row per category, one column per month → 130+ columns. Easy for humans, awkward for databases.
- **Long / tidy** (final): one row = one group + one month + one value. A new month just adds rows. This is the basis of **data modelling**.

44,749 rows ≈ ~340 categories (main groups down to single items) × 132 months.

> ⚠️ **To check later:** the data stopped at **2025M12**. SSB may publish newer months in a new table with a new base year — fine for learning, can switch later.

Committed as: `Add SSB KPI extract script` ✅

---

## ☁️ Stage 2 — Load ✅

### 1. Google Cloud project
- Created project **`rubinur-dataeg`** in the BigQuery console (see project card above).
- **Billing check:** ☰ menu → **Billing** → *"This project has no billing account"* ✅ **sandbox confirmed, free.**
  - "No billing account" = sandbox, completely free.
  - Billing account linked = still free within the free tier (10 GB storage, 1 TB queries per month); my data is ~1 MB. Optional safety net: **Billing → Budgets & alerts**.
- Sandbox note: tables expire after 60 days — just re-run the scripts to rebuild.

### 2. Next steps
- [x] Create dataset ✅ (23 Dec): Explorer → **⋮** next to project → **Create dataset** → ID `raw`, location `EU` — leave *"Link to an external dataset"* unticked
- [x] Upload CSV by hand ✅ (23 Dec): **⋮** next to `raw` → **Create table** → Upload `data/kpi_raw.csv` → Destination table `kpi`, table type *Native table* → ✅ Auto detect
- [x] First query ✅:
  ```sql
  SELECT * FROM raw.kpi LIMIT 10;
  ```
- [x] Automate the upload with `load/load_kpi.py` ✅ → `Loaded 44748 rows into rubinur-dataeg.raw.kpi`

### 3. Connecting my Mac to Google Cloud (one time)
```bash
conda install -c conda-forge google-cloud-sdk -y     # installs gcloud (v596.0.1)
gcloud auth application-default login                # browser: same Google account → Select all → Continue
gcloud auth application-default set-quota-project rubinur-dataeg   # removes the "quota project" warning
```
**Why:** scripts on my Mac need permission to write to my BigQuery project. The login saves a credentials file on my Mac (never in Git).

### 4. The load script: `load/load_kpi.py`
| Setting | Why |
|---|---|
| `skip_leading_rows=1` | skip the CSV header line |
| explicit `schema` (all `STRING`) | name the columns myself; keep raw data exactly as it arrives |
| `WRITE_TRUNCATE` | replace the table on every run, so re-running is safe (*idempotent*) |
| `job.result()` | wait for BigQuery to finish before printing the row count |

Run: `python load/load_kpi.py`

### 💡 Lesson: why auto-detect failed
When every column looks like text (the index has `..` for missing values), BigQuery can't tell the header from the data → it named columns `string_field_0/1/2` and loaded the header as a row. Fix: give the schema explicitly and skip 1 header row — now done in code, so it can't go wrong again.

**Raw layer = text.** Converting `KpiIndMnd` to numbers and `Tid` to dates happens later in dbt. That's ELT: load as-is, transform in the warehouse.

---

## 🔄 Stage 3 — Transform with dbt ✅

### 1. Create and connect the dbt project
```bash
dbt init kpi_dbt          # bigquery → 1 (oauth) → rubinur-dataeg → analytics → 4 → 300 → EU
cd kpi_dbt
dbt debug                 # "All checks passed!"
```
- Settings live in `~/.dbt/profiles.yml` (on my Mac, **not** in Git — good practice).
- dbt builds into the BigQuery dataset **`analytics`**; `raw` is never touched.

### 2. The layers I built
| Layer | File | Built as | What it does |
|---|---|---|---|
| Source | `models/staging/sources.yml` | — | points dbt at `rubinur-dataeg.raw.kpi` |
| Staging | `models/staging/stg_kpi.sql` | **view** | English names, `2024M01` → real date, year/month, text → number, SSB `.`/`..` → NULL |
| Mart | `models/marts/kpi_yearly_change.sql` | **table** (44.7k rows) | 12-month inflation per group with `LAG(cpi_index, 12)` |

- Views vs tables set in `dbt_project.yml` (`staging: view`, `marts: table`).
- The mart reads `{{ ref('stg_kpi') }}`, so dbt knows the order: raw → staging → mart.

### 3. Tests (7/7 pass)
- `not_null` on group and date, in both models (`.yml` files)
- Custom singular test `tests/assert_one_row_per_group_and_month.sql` — no duplicates

### 4. Commands
```bash
dbt run      # build models
dbt test     # run tests
dbt build    # run + test, in the right order  ← the one I use
dbt docs generate && dbt docs serve   # browsable docs + lineage graph
```

### 💡 Window function: LAG
`lag(cpi_index, 12) over (partition by consumer_group order by month_date)`
= within each group, sorted by month, take the value 12 rows back (same month last year).
Inflation = (this year − last year) / last year × 100.

### 💡 Check against SSB
```sql
select month_date, cpi_index, yoy_change_pct
from `rubinur-dataeg.analytics.kpi_yearly_change`
where consumer_group = 'TOTAL'
order by month_date desc limit 12
```

## 🏁 Stage 4 — Finish ✅

### 1. One command for everything: `run_pipeline.sh`
```bash
cd ~/github-projects/ssb-kpi-pipeline
bash run_pipeline.sh      # extract → load → dbt build, stops at the first error
```
- `set -euo pipefail` = stop immediately if any step fails (no half-finished runs).
- First full run: 27 Dec 2026, all 3 stages OK, 7/7 tests passed.

### 2. `requirements.txt`
Lists the packages (`requests`, `google-cloud-bigquery`, `dbt-core`, `dbt-bigquery`) so anyone can set up with `pip install -r requirements.txt`.

### 3. README
Front page on GitHub: Mermaid flow diagram (GitHub draws it), what each step does, the SSB validation (2025 matches to one decimal), how to run, folder layout.

### 4. Lineage picture
```bash
cd kpi_dbt && dbt docs generate && dbt docs serve
```
Blue circle (bottom right) → screenshot (Cmd+Shift+4) → save as `docs/lineage.png`.

### Ideas for later
- GitHub Actions to run the pipeline every month
- A small dashboard (Looker Studio / Power BI) on `kpi_yearly_change`
- Switch to SSB's newer 2025 = 100 tables

---

## 🧯 Troubleshooting log

| Problem | Cause | Fix |
|---|---|---|
| **"Bad credentials"** on *Clone from GitHub* | old, expired GitHub sign-in saved in VS Code | Accounts icon (bottom left) → GitHub → **Sign Out** → sign in again → **Authorize Visual Studio Code** |
| README missing after clone | "Add a README" not ticked on GitHub | created it myself — became my first commit |
| `MAMBA_ROOT_PREFIX` warnings in terminal | Miniforge start-up notice, harmless | optional: `echo 'export MAMBA_ROOT_PREFIX="$HOME/miniforge3"' >> ~/.zshrc` |
| "Invalid Python interpreter selected" | VS Code pointed at an old Python | `Cmd+Shift+P` → **Python: Select Interpreter** → `dataeng` |
| dbt showed `1.13.0-b1 … Ahead of latest` | pip installed a beta | `pip install "dbt-core~=1.12.0"` |
| BigQuery table had columns `string_field_0/1/2` | auto-detect couldn't find the header (all-text columns) | explicit schema + skip 1 header row in `load_kpi.py` |
| Header line loaded as row 1 | *Header rows to skip* not set | same: the load script sets `skip_leading_rows=1` |
| `gcloud: command not found` | Google Cloud SDK not installed | `conda install -c conda-forge google-cloud-sdk -y` |
| `set-quota-project` error "credentials have not been set up" | ran before logging in | run `gcloud auth application-default login` first |
| UserWarning "without a quota project" | quota project not set | `gcloud auth application-default set-quota-project rubinur-dataeg` |
| "dbt v2 is available" message | announcement only | ignore — staying on dbt v1 |
| Terminal text turned black on black | VS Code colour theme | drag mouse to highlight, or new terminal (trash icon), or Mac **Terminal** app |
| `dbt debug`: *Not found: Project ubinur-dataeg* | typo when answering `dbt init` | `sed -i '' 's/: ubinur-dataeg/: rubinur-dataeg/' ~/.dbt/profiles.yml` |
| `dbt run` opened a dbt sign-in page (auth.state.dbt.com) | bundled **dbt State** add-on (dbt Labs cloud) switched itself on | Ctrl+C, then `pip uninstall -y dbt-state` — not needed for dbt Core |
| `Ctrl+`` ` doesn't open terminal | Norwegian keyboard layout | **Terminal → New Terminal** from the menu bar |

---

## 📖 Glossary

| Term | Plain meaning |
|---|---|
| **API** | a web address that returns data for a program instead of a web page |
| **Repository (repo)** | a project folder tracked by Git |
| **Commit** | a saved snapshot of changes, with a message |
| **Push / Sync** | upload commits to GitHub |
| **Clone** | download a GitHub repo to my computer |
| **`.gitignore`** | list of files Git should never upload |
| **Environment** | an isolated set of Python packages for one project |
| **Data warehouse** | a large cloud database built for analysis (BigQuery) |
| **Dataset** (BigQuery) | a folder of tables |
| **ELT** | Extract → Load → Transform |
| **dbt** | tool to write SQL transformations as files, with tests and docs |
| **Long / tidy data** | one observation per row |

---

## 🎯 For my CV (once finished)
> Built an end-to-end ELT pipeline: Python extraction from the SSB API, loading into Google BigQuery, dbt models with tests and documentation, version-controlled on GitHub.
