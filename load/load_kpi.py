"""Load data/kpi_raw.csv into BigQuery table raw.kpi (replaces the table each run)."""
from google.cloud import bigquery

PROJECT_ID = "rubinur-dataeg"
TABLE_ID = f"{PROJECT_ID}.raw.kpi"
CSV_PATH = "data/kpi_raw.csv"


def main():
    client = bigquery.Client(project=PROJECT_ID)
    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        skip_leading_rows=1,                              # skip the header line
        schema=[                                          # all text in the raw layer
            bigquery.SchemaField("Konsumgrp", "STRING"),
            bigquery.SchemaField("Tid", "STRING"),
            bigquery.SchemaField("KpiIndMnd", "STRING"),
        ],
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,  # overwrite each run
    )
    with open(CSV_PATH, "rb") as f:
        job = client.load_table_from_file(f, TABLE_ID, job_config=job_config)
    job.result()                                          # wait until finished
    table = client.get_table(TABLE_ID)
    print(f"Loaded {table.num_rows} rows into {TABLE_ID}")


if __name__ == "__main__":
    main()
