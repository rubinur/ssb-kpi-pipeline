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
- [ ] **Stage 2 — Load:** data into BigQuery *(in progress — project created)*
- [ ] **Stage 3 — Transform:** dbt models, tests and documentation
- [ ] **Stage 4 — Finish:** README, run script, optional automation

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

## ☁️ Stage 2 — Load (in progress)

### 1. Google Cloud project
- Created project **`rubinur-dataeg`** in the BigQuery console (see project card above).
- **Billing check:** ☰ menu → **Billing** → *"This project has no billing account"* ✅ **sandbox confirmed, free.**
  - "No billing account" = sandbox, completely free.
  - Billing account linked = still free within the free tier (10 GB storage, 1 TB queries per month); my data is ~1 MB. Optional safety net: **Billing → Budgets & alerts**.
- Sandbox note: tables expire after 60 days — just re-run the scripts to rebuild.

### 2. Next steps
- [ ] Create dataset: Explorer → **⋮** next to project → **Create dataset** → ID `raw`, location `EU`
- [ ] Upload CSV by hand: **⋮** next to `raw` → **Create table** → Upload `data/kpi_raw.csv` → table `kpi` → ✅ Auto detect
- [ ] First query:
  ```sql
  SELECT * FROM raw.kpi LIMIT 10;
  ```
- [ ] Automate the upload with `load/load_kpi.py`

---

## 🔄 Stage 3 — Transform with dbt *(to do)*
- `dbt init` → BigQuery, OAuth, project `rubinur-dataeg`
- `staging/stg_kpi.sql` → tidy columns, turn `2024M03` into a real date
- `marts/kpi_yearly_change.sql` → yearly % change per group (window function `LAG`)
- Tests (`not_null`, `accepted_values`) and docs: `dbt run` · `dbt test` · `dbt docs generate`
- Free course alongside: **dbt Fundamentals** at learn.getdbt.com

## 🏁 Stage 4 — Finish *(to do)*
- README with diagram, how to run, and one finding
- `run_pipeline.sh` to run everything in order
- Optional: GitHub Actions to run it monthly

---

## 🧯 Troubleshooting log

| Problem | Cause | Fix |
|---|---|---|
| **"Bad credentials"** on *Clone from GitHub* | old, expired GitHub sign-in saved in VS Code | Accounts icon (bottom left) → GitHub → **Sign Out** → sign in again → **Authorize Visual Studio Code** |
| README missing after clone | "Add a README" not ticked on GitHub | created it myself — became my first commit |
| `MAMBA_ROOT_PREFIX` warnings in terminal | Miniforge start-up notice, harmless | optional: `echo 'export MAMBA_ROOT_PREFIX="$HOME/miniforge3"' >> ~/.zshrc` |
| "Invalid Python interpreter selected" | VS Code pointed at an old Python | `Cmd+Shift+P` → **Python: Select Interpreter** → `dataeng` |
| dbt showed `1.13.0-b1 … Ahead of latest` | pip installed a beta | `pip install "dbt-core~=1.12.0"` |
| "dbt v2 is available" message | announcement only | ignore — staying on dbt v1 |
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
