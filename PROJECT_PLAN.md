# Day 5 Tool Project Plan

## Goal

Build an R package that accepts user-provided case data and precipitation data, aligns them to a common interval, fits a disease-specific compartmental model with and without precipitation forcing, and compares model performance.

## Recommended architecture

1. **R package backend first**
   - validation
   - time alignment
   - disease defaults
   - model simulation
   - model fitting
   - model comparison
   - plotting/report generation later

2. **Shiny/HTML frontend later**
   - upload spreadsheets
   - map columns
   - select disease
   - run model comparison
   - download report

## Current package prototype

Package folder:

```text
day 5 make a tool/
```

Package name:

```text
precipEpiFit
```

Supported diseases:

- `influenza`
- `lepto`
- `measles`

## Modeling plan

### Base model without precipitation

Transmission uses a fitted baseline transmission rate:

```text
beta_t = beta
```

### Model with precipitation

Transmission is modified by standardized precipitation:

```text
beta_t = beta * exp(theta_precip * precip_z_t)
```

where:

```text
precip_z_t = (precip_t - mean(precip)) / sd(precip)
```

## Disease-specific structures

| Disease | Model | Notes |
|---|---|---|
| influenza | SIRS | waning immunity; precipitation exploratory |
| lepto | SIR_env | precipitation expected to improve fit |
| measles | SEIR | precipitation used as negative-control covariate |

## Example data strategy

Example data files are stored in:

```text
inst/extdata/
```

### Self-contained source data

All source files used to create examples are cached inside the package under:

```text
data-raw/source_data/
```

The package no longer depends on reading data from other course folders.

### Leptospirosis

- Case data: Brazil monthly leptospirosis cases from the earlier course source file, copied into this package as `data-raw/source_data/source_2020_to_2025_lepto_data.csv`.
- Precipitation: Brazil NASA POWER monthly precipitation copied into this package as `data-raw/source_data/source_brazil_national_monthly_precipitation.csv`.

### Influenza

- Case data: real CDC FluView influenza-like illness visits from the Delphi Epidata API for Washington State, aggregated from weekly data to monthly data for 2015-2019.
- Precipitation: NASA POWER monthly precipitation for the Washington State centroid, 2015-2019.
- 2020 data are intentionally excluded.

### Measles

- Case data: real CDC annual United States measles case counts for 2013-2019 from the CDC Measles Cases and Outbreaks page and linked CDC/MMWR annual summaries.
- Precipitation: NASA POWER precipitation for the contiguous U.S. geographic centroid, summed to annual totals for 2013-2019.
- 2020 data are intentionally excluded.

## Next milestones

1. Prepare GitHub-facing setup instructions and screenshots/GIFs for the Shiny app.
2. Add optional ShinyApps.io or Posit Connect deployment notes.
3. Add end-to-end Shiny/server helper tests where feasible.
4. Refine the generated HTML report styling and explanatory text.
5. Add sample upload CSV templates for users.

## Optional model-improvement priorities

These are useful but intentionally on standby while the reporting and Shiny workflow are developed:

1. Add negative binomial likelihood.
2. Add precipitation lags and moving-average precipitation windows.
3. Add uncertainty intervals.
4. Improve model initialization.
5. Optionally add county/station-level environmental data for future sub-state influenza examples.
