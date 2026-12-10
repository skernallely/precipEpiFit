# precipEpiFit

`precipEpiFit` is an R package and Shiny app for fitting compartmental disease models with and without precipitation forcing.

The intended workflow is:

1. User provides case data.
2. User provides precipitation data.
3. Tool aligns both time series to a common interval.
4. User selects a disease: `influenza`, `lepto`, or `measles`.
5. Tool fits two models:
   - without precipitation forcing
   - with precipitation-modified transmission
6. Tool compares the fits using AIC, BIC, RMSE, MAE, correlation, and log-likelihood.


### Installing the package

Install the package from GitHub with:

```r
install.packages("remotes")
remotes::install_github("skernallely/precipEpiFit")
library(precipEpiFit)
launch_precip_epi_app()
```

Users can also run the app directly from GitHub without installing the package, but they still need the runtime dependencies:

```r
install.packages(c("shiny", "ggplot2", "dplyr", "lubridate", "rmarkdown"))
shiny::runGitHub("precipEpiFit", "skernallely", subdir = "inst/app")
```

## Run the Shiny app

[Open the precipEpiFit Shiny app](https://skernallely.shinyapps.io/precipEpiFit/)

Or launch the app after installing/loading the package:

```r
library(precipEpiFit)
launch_precip_epi_app()
```

The app supports:

- bundled example datasets
- user-uploaded case and precipitation CSV files
- column mapping for uploaded files
- disease, interval, and population settings
- model comparison diagnostics
- model-input summaries
- precipitation, fitted-case, residual, and comparison plots
- downloadable report ZIP with HTML, Rmd, CSV artifacts, and PNG plots

## Data

You can upload your own case and precipitation data for influenza, leptospirosis or measles.

Example data are also available for all three supported diseases:

| Disease | Case data | Precipitation data |
|---|---|---|
| influenza | real CDC FluView/Delphi Washington influenza-like illness visits, aggregated monthly, 2015-2019 | NASA POWER Washington State centroid monthly precipitation |
| lepto | extracted Brazil monthly leptospirosis data, 2020-2025 | extracted Brazil NASA POWER monthly precipitation |
| measles | real CDC annual United States measles case counts, 2013-2019 | NASA POWER contiguous-U.S.-centroid annual precipitation |

## Basic usage after installing/loading package

```r
library(precipEpiFit)

ex <- load_example_dataset("lepto")

result <- run_precip_model_comparison(
  case_data = ex$cases,
  precip_data = ex$precipitation,
  disease = "lepto",
  population = 215000000,
  interval = "month",
  case_date_col = "date",
  case_col = "cases",
  precip_date_col = "date",
  precip_col = "precipitation"
)

result$comparison
```

## Features

### Disease defaults

Use:

```r
list_supported_diseases()
get_disease_defaults("influenza")
get_disease_defaults("lepto")
get_disease_defaults("measles")
```

### Diagnostics summary

After running `run_precip_model_comparison()`, use:

```r
diagnostics <- summarize_model_diagnostics(result)
print(diagnostics)
diagnostics$overview
diagnostics$input_summary
diagnostics$parameters
```

The diagnostics object includes:

- overall model run metadata
- case and precipitation input summaries
- model comparison metrics
- fitted parameters for both models
- plain-language interpretation
- aligned model inputs

### HTML report generation

After running `run_precip_model_comparison()`, use:

```r
report <- generate_model_report(
  result,
  output_file = "model_report.html",
  output_dir = "outputs/report",
  title = "Precipitation model diagnostics"
)

report$report_html
```

The report generator writes:

- an HTML report if `rmarkdown`/Pandoc are available
- a reusable `model_report.Rmd`
- CSV diagnostics and model-input artifacts
- PNG diagnostic plots

### Plotting helpers

After running `run_precip_model_comparison()`, use:

```r
plot_observed_vs_predicted(result)
plot_residuals(result)
plot_precipitation_timeseries(result)
plot_precipitation_effect(result$fit_with_precipitation)
plot_model_comparison(result$comparison, metric = "AIC")
```

## Important limitations

This is an initial package skeleton/prototype. The model fitting currently uses a simple deterministic discrete-time model and Poisson likelihood. The Shiny upload interface, diagnostics, and report generator are now available as a usable base for GitHub sharing.

Optional model-improvement priorities are on standby:

- negative binomial likelihood
- precipitation lags and moving averages
- uncertainty intervals
- better initialization
- optional replacement of Washington centroid precipitation with county/station-level precipitation if sub-state influenza examples are added
