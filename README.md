# SSB KPI pipeline

An end-to-end ELT data pipeline built as a learning project:

1. **Extract**: fetch the consumer price index (KPI, table 03013) from Statistics Norway's open API
2. **Load**: load the raw data into Google BigQuery
3. **Transform**: clean and model the data with dbt, with tests and documentation

Tools: Python, SQL, BigQuery, dbt, Git

*Work in progress.*