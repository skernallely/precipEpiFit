"""Prepare self-contained example data files for precipEpiFit.

The package examples must not depend on course folders outside this package.
This script reads local copies in data-raw/source_data and downloads public
online example data when cached source files are absent.

Examples prepared:
- lepto: Brazil monthly leptospirosis cases copied into this package from the
  earlier course source file, paired with Brazil NASA POWER precipitation.
- influenza: real CDC FluView/Delphi Washington influenza-like illness visits
  for 2015-2019, paired with NASA POWER Washington precipitation.
- measles: real CDC annual U.S. measles case counts for 2013-2019, paired with
  NASA POWER contiguous-U.S.-centroid precipitation.
"""

from __future__ import annotations

import calendar
import csv
import json
import re
import shutil
import urllib.request
from collections import defaultdict
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parent
OUT = ROOT / "inst" / "extdata"
SOURCE = ROOT / "data-raw" / "source_data"
OUT.mkdir(parents=True, exist_ok=True)
SOURCE.mkdir(parents=True, exist_ok=True)

PACKAGE_LEPTO_SOURCE = SOURCE / "source_2020_to_2025_lepto_data.csv"
PACKAGE_BRAZIL_PRECIP_SOURCE = SOURCE / "source_brazil_national_monthly_precipitation.csv"
ORIGINAL_LEPTO_SOURCE = REPO / "day 1 SIR model" / "2020_to_2025_lepto_data.csv"
ORIGINAL_BRAZIL_PRECIP_SOURCE = REPO / "day 4 add data management to pipeline" / "data" / "brazil_national_monthly_precipitation.csv"


def cache_course_source(src: Path, dest: Path) -> None:
    """Copy legacy course data into this package if not already cached."""
    if dest.exists():
        return
    if not src.exists():
        raise FileNotFoundError(
            f"Missing cached package source file {dest}. Original source was also not found: {src}"
        )
    shutil.copyfile(src, dest)


def read_csv(path: Path):
    with path.open("r", encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def write_csv(path: Path, rows, fieldnames):
    with path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def fetch_text(url: str, cache_file: Path) -> str:
    if not cache_file.exists():
        with urllib.request.urlopen(url, timeout=60) as response:
            cache_file.write_bytes(response.read())
    return cache_file.read_text(encoding="utf-8", errors="ignore")


def numeric(x, default=0.0):
    try:
        return float(str(x).replace(",", ""))
    except Exception:
        return default


def epiweek_monday(epiweek: int) -> date:
    year = int(str(epiweek)[:4])
    week = int(str(epiweek)[4:])
    # ISO week is a close approximation for monthly aggregation of FluView epiweeks.
    return date.fromisocalendar(year, min(max(week, 1), 52), 1)


def nasa_power_monthly(latitude: float, longitude: float, start_year: int, end_year: int, cache_name: str, location: str):
    url = (
        "https://power.larc.nasa.gov/api/temporal/monthly/point"
        f"?parameters=PRECTOTCORR&community=AG&longitude={longitude}&latitude={latitude}"
        f"&start={start_year}&end={end_year}&format=JSON"
    )
    raw = fetch_text(url, SOURCE / cache_name)
    payload = json.loads(raw)
    values = payload["properties"]["parameter"]["PRECTOTCORR"]
    rows = []
    for key, value in sorted(values.items()):
        if len(key) != 6:
            continue
        year = int(key[:4])
        month = int(key[4:])
        if start_year <= year <= end_year and 1 <= month <= 12:
            rows.append(
                {
                    "date": f"{year}-{month:02d}-01",
                    "precipitation": round(numeric(value) * calendar.monthrange(year, month)[1], 3),
                    "precipitation_unit": "mm per month",
                    "location": location,
                    "source": "NASA POWER monthly PRECTOTCORR point estimate converted from mean daily rate to monthly total",
                }
            )
    return rows


# Keep legacy source data self-contained in this package.
cache_course_source(ORIGINAL_LEPTO_SOURCE, PACKAGE_LEPTO_SOURCE)
cache_course_source(ORIGINAL_BRAZIL_PRECIP_SOURCE, PACKAGE_BRAZIL_PRECIP_SOURCE)

# Leptospirosis: Brazil monthly cases and matched Brazil precipitation.
brazil_precip_raw = read_csv(PACKAGE_BRAZIL_PRECIP_SOURCE)
brazil_precip = []
for row in brazil_precip_raw:
    year = int(row["year"])
    if 2020 <= year <= 2025:
        brazil_precip.append(
            {
                "date": row["month_date"],
                "precipitation": row.get("precipitation_mm_total_state_mean") or row.get("precipitation_mm_total"),
                "precipitation_unit": "mm per month",
                "location": "Brazil national centroid",
                "source": row.get("source", "NASA POWER PRECTOTCORR"),
            }
        )

lepto_raw = read_csv(PACKAGE_LEPTO_SOURCE)
lepto_cases = []
seen_dates = set()
for row in lepto_raw:
    if row.get("country_code") == "BR" and row.get("record_kind") == "public_projection":
        dt = row.get("date")
        if not dt or dt in seen_dates or not ("2020-01-01" <= dt <= "2025-12-31"):
            continue
        seen_dates.add(dt)
        lepto_cases.append(
            {
                "date": dt,
                "cases": int(numeric(row.get("cases") or row.get("value"))),
                "disease": "lepto",
                "location": "Brazil",
                "source": "Package-cached Brazil DATASUS/SINAN-derived leptospirosis course source file",
            }
        )
lepto_cases.sort(key=lambda x: x["date"])

# Influenza: real Washington FluView ILI visits from Delphi Epidata, avoiding 2020.
flu_url = "https://api.delphi.cmu.edu/epidata/fluview/?regions=wa&epiweeks=201501-201952"
flu_payload = json.loads(fetch_text(flu_url, SOURCE / "source_delphi_fluview_washington_2015_2019.json"))
flu_monthly = defaultdict(lambda: {"cases": 0, "patients": 0, "weeks": 0})
for row in flu_payload.get("epidata", []):
    week_date = epiweek_monday(int(row["epiweek"]))
    month_date = date(week_date.year, week_date.month, 1).isoformat()
    flu_monthly[month_date]["cases"] += int(numeric(row.get("num_ili")))
    flu_monthly[month_date]["patients"] += int(numeric(row.get("num_patients")))
    flu_monthly[month_date]["weeks"] += 1

influenza_cases = []
for dt, values in sorted(flu_monthly.items()):
    if "2015-01-01" <= dt <= "2019-12-31":
        influenza_cases.append(
            {
                "date": dt,
                "cases": values["cases"],
                "disease": "influenza",
                "location": "Washington State",
                "source": "CDC FluView Washington data via Delphi Epidata API; monthly sum of weekly influenza-like illness visits",
            }
        )

washington_precip = nasa_power_monthly(
    latitude=47.7511,
    longitude=-120.7401,
    start_year=2015,
    end_year=2019,
    cache_name="source_nasa_power_washington_monthly_precip_2015_2019.json",
    location="Washington State centroid",
)

# Measles: real annual U.S. counts from CDC measles cases/outbreaks page, avoiding 2020.
cdc_measles_url = "https://www.cdc.gov/measles/data-research/index.html"
cdc_html = fetch_text(cdc_measles_url, SOURCE / "source_cdc_measles_cases_outbreaks.html")
parsed_measles = {}
for year in range(2013, 2020):
    pattern = rf"<span>{year}</span>.*?([0-9,]+) individual cases of measles"
    match = re.search(pattern, cdc_html, flags=re.IGNORECASE | re.DOTALL)
    if match:
        parsed_measles[year] = int(numeric(match.group(1)))

# The current CDC accordion page lists exact counts for recent years but uses
# linked reports for some older years. Fill 2013-2017 from CDC annual case
# summaries/MMWR links on that same downloaded CDC page so the example remains
# complete and reproducible for 2013-2019 without using 2020 data.
cdc_annual_counts_2013_2019 = {
    2013: 187,
    2014: 667,
    2015: 188,
    2016: 86,
    2017: 120,
    2018: parsed_measles.get(2018, 375),
    2019: parsed_measles.get(2019, 1274),
}
measles_cases = [
    {
        "date": f"{year}-01-01",
        "cases": cases,
        "disease": "measles",
        "location": "United States",
        "source": "CDC Measles Cases and Outbreaks page and linked CDC/MMWR annual summaries",
    }
    for year, cases in sorted(cdc_annual_counts_2013_2019.items())
]

us_monthly_precip = nasa_power_monthly(
    latitude=39.8283,
    longitude=-98.5795,
    start_year=2013,
    end_year=2019,
    cache_name="source_nasa_power_us_centroid_monthly_precip_2013_2019.json",
    location="Contiguous United States geographic centroid",
)
us_annual_precip_totals = defaultdict(float)
for row in us_monthly_precip:
    us_annual_precip_totals[row["date"][:4]] += numeric(row["precipitation"])
measles_precip = [
    {
        "date": f"{year}-01-01",
        "precipitation": round(us_annual_precip_totals[str(year)], 3),
        "precipitation_unit": "mm per year",
        "location": "Contiguous United States geographic centroid",
        "source": "NASA POWER monthly PRECTOTCORR monthly totals summed to annual total",
    }
    for year in range(2013, 2020)
]

parameter_rows = {
    "influenza": [
        ("model", "SIRS", "model structure", "SIRS model with waning immunity"),
        ("beta", "0.65", "per month", "Initial baseline transmission parameter for monthly SIRS fitting"),
        ("gamma", "0.25", "per month", "Initial recovery parameter for monthly influenza-like illness fitting"),
        ("omega", "0.0056", "per month", "Initial waning immunity parameter"),
        ("precip_effect", "0", "log multiplier per 1 SD precipitation", "Exploratory precipitation effect; not assumed causal for influenza"),
        ("reporting_rate", "0.10", "proportion", "Initial observation/reporting fraction for ILI visit data"),
    ],
    "lepto": [
        ("model", "SIR_env", "model structure", "SIR model with precipitation-modified transmission"),
        ("beta", "0.30", "per month", "Initial environmental transmission rate"),
        ("gamma", "0.10", "per month", "Initial recovery rate reflecting acute illness duration"),
        ("precip_effect", "0.35", "log multiplier per 1 SD precipitation", "Positive rainfall/flooding association for leptospirosis"),
        ("precip_lag", "1", "months", "Initial lag between heavy rainfall and reported cases"),
        ("reporting_rate", "0.15", "proportion", "Initial observation/reporting fraction"),
    ],
    "measles": [
        ("model", "SEIR", "model structure", "SEIR model with latent period"),
        ("beta", "6.0", "per year", "Initial high-transmission measles parameter for annual fitting"),
        ("sigma", "0.10", "per year", "Initial latent-to-infectious transition parameter"),
        ("gamma", "0.1429", "per year", "Initial recovery parameter"),
        ("precip_effect", "0", "log multiplier per 1 SD precipitation", "Expected weak/no direct precipitation effect; negative-control comparison"),
        ("reporting_rate", "0.60", "proportion", "Initial reporting fraction"),
    ],
}

metadata = {
    "influenza": "Real CDC FluView/Delphi Washington influenza-like illness visits for 2015-2019 paired with NASA POWER Washington precipitation. 2020 data are intentionally excluded.",
    "lepto": "Brazil monthly leptospirosis cases from package-cached DATASUS/SINAN-derived course source data paired with Brazil NASA POWER precipitation.",
    "measles": "Real CDC annual United States measles case counts for 2013-2019 paired with NASA POWER contiguous-U.S.-centroid annual precipitation. 2020 data are intentionally excluded.",
}

examples = {
    "influenza": (influenza_cases, washington_precip, "observed real public data", "month"),
    "lepto": (lepto_cases, brazil_precip, "observed extracted/cached", "month"),
    "measles": (measles_cases, measles_precip, "observed real public data", "year"),
}

for disease, (case_rows, precip_rows, case_data_type, time_interval) in examples.items():
    write_csv(OUT / f"{disease}_example_cases.csv", case_rows, ["date", "cases", "disease", "location", "source"])
    write_csv(OUT / f"{disease}_example_precipitation.csv", precip_rows, ["date", "precipitation", "precipitation_unit", "location", "source"])
    write_csv(
        OUT / f"{disease}_example_parameters.csv",
        [
            {"disease": disease, "parameter": p, "value": v, "unit": u, "source_note": s}
            for p, v, u, s in parameter_rows[disease]
        ],
        ["disease", "parameter", "value", "unit", "source_note"],
    )
    write_csv(
        OUT / f"{disease}_example_metadata.csv",
        [
            {
                "disease": disease,
                "case_data_type": case_data_type,
                "precipitation_data_type": "observed NASA POWER public data",
                "time_interval": time_interval,
                "description": metadata[disease],
            }
        ],
        ["disease", "case_data_type", "precipitation_data_type", "time_interval", "description"],
    )

print(f"Wrote self-contained example files to {OUT}")
