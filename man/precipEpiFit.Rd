\name{precipEpiFit}
\alias{precipEpiFit}
\alias{align_case_precip_data}
\alias{compare_precip_models}
\alias{fit_compartment_model}
\alias{generate_model_report}
\alias{get_disease_defaults}
\alias{launch_precip_epi_app}
\alias{list_supported_diseases}
\alias{load_example_dataset}
\alias{plot_model_comparison}
\alias{plot_observed_vs_predicted}
\alias{plot_precipitation_effect}
\alias{plot_precipitation_timeseries}
\alias{plot_residuals}
\alias{run_precip_model_comparison}
\alias{simulate_compartment_model}
\alias{summarize_model_diagnostics}
\alias{validate_case_data}
\alias{validate_precip_data}
\docType{package}
\title{precipEpiFit: precipitation and disease model comparison}
\description{
Tools to validate case and precipitation time series, align time intervals,
fit disease-specific compartmental models with and without precipitation forcing,
compare model performance, summarize diagnostics, generate reports, and launch a
Shiny app.
}
\details{
Main workflow functions include \code{load_example_dataset()},
\code{run_precip_model_comparison()}, \code{summarize_model_diagnostics()},
\code{generate_model_report()}, and \code{launch_precip_epi_app()}.
}
\seealso{
Project repository: \url{https://github.com/skernallely/precipEpiFit}
}
\examples{
\dontrun{
library(precipEpiFit)
ex <- load_example_dataset("lepto")
result <- run_precip_model_comparison(
  case_data = ex$cases,
  precip_data = ex$precipitation,
  disease = "lepto",
  population = 215000000,
  interval = "month"
)
summarize_model_diagnostics(result)
launch_precip_epi_app()
}
}
