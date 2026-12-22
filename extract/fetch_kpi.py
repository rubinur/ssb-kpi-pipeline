"""Fetch the consumer price index (KPI, table 03013) from Statistics Norway's API."""
from pathlib import Path
import requests

URL = (
    "https://data.ssb.no/api/pxwebapi/v2/tables/03013/data"
    "?lang=en"
    "&valueCodes[Konsumgrp]=*"            # all consumption groups
    "&valueCodes[ContentsCode]=KpiIndMnd" # monthly index (2015=100)
    "&valueCodes[Tid]=from(2015M01)" 
    "&stub=Konsumgrp,Tid"                 # rows: one per group and month
    "&heading=ContentsCode"      # from January 2015
    "&outputFormat=csv"
)

def main():
    response = requests.get(URL, timeout=60)
    response.raise_for_status()           # stop with a clear error if the request failed
    Path("data").mkdir(exist_ok=True)
    out = Path("data/kpi_raw.csv")
    out.write_bytes(response.content)
    print(f"Saved {out} ({len(response.content) // 1024} KB)")

if __name__ == "__main__":
    main()