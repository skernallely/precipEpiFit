# Run an example precipEpiFit workflow from the package source tree.
#
# Usage from the package root:
#   Rscript scripts/run_example_workflow.R lepto
#   Rscript scripts/run_example_workflow.R influenza
#   Rscript scripts/run_example_workflow.R measles

load_package_or_source <- function() {
  if (requireNamespace("precipEpiFit", quietly = TRUE)) {
    library(precipEpiFit)
    return(invisible(TRUE))
  }

  r_files <- list.files("R", pattern = "[.]R$", full.names = TRUE)
  if (length(r_files) == 0) {
    stop("Could not find R/*.R files. Run this script from the package root.")
  }

  for (file in r_files) {
    source(file)
  }
  invisible(TRUE)
}

population_for_example <- function(disease) {
  switch(
    disease,
    influenza = 7800000,
    lepto = 215000000,
    measles = 340000000,
    100000
  )
}

interval_for_example <- function(example) {
  if (!is.null(example$metadata) && "time_interval" %in% names(example$metadata)) {
    interval <- example$metadata$time_interval[1]
    if (!is.na(interval) && nzchar(interval)) return(interval)
  }
  "month"
}

save_plot <- function(plot, path, width = 9, height = 5) {
  ggplot2::ggsave(filename = path, plot = plot, width = width, height = height, dpi = 300)
  message("Wrote ", path)
}

load_package_or_source()

if (!requireNamespace("ggplot2", quietly = TRUE)) {
  stop("The example workflow requires ggplot2 for plotting.")
}

args <- commandArgs(trailingOnly = TRUE)
disease <- if (length(args) >= 1) tolower(args[[1]]) else "lepto"
disease <- match.arg(disease, list_supported_diseases())

message("Running example workflow for: ", disease)
example <- load_example_dataset(disease)
interval <- interval_for_example(example)
population <- population_for_example(disease)

result <- run_precip_model_comparison(
  case_data = example$cases,
  precip_data = example$precipitation,
  disease = disease,
  population = population,
  interval = interval,
  case_date_col = "date",
  case_col = "cases",
  precip_date_col = "date",
  precip_col = "precipitation"
)

output_dir <- file.path("outputs", "example_workflow", disease)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

comparison_path <- file.path(output_dir, "model_comparison.csv")
write.csv(result$comparison, comparison_path, row.names = FALSE)
message("Wrote ", comparison_path)

fitted_without <- result$fit_without_precipitation$fitted
fitted_with <- result$fit_with_precipitation$fitted
write.csv(fitted_without, file.path(output_dir, "fitted_without_precipitation.csv"), row.names = FALSE)
write.csv(fitted_with, file.path(output_dir, "fitted_with_precipitation.csv"), row.names = FALSE)
write.csv(result$aligned_data, file.path(output_dir, "aligned_model_inputs.csv"), row.names = FALSE)

 diagnostics <- summarize_model_diagnostics(result)
write.csv(diagnostics$overview, file.path(output_dir, "diagnostics_overview.csv"), row.names = FALSE)
write.csv(diagnostics$input_summary, file.path(output_dir, "input_summary.csv"), row.names = FALSE)
write.csv(diagnostics$parameters, file.path(output_dir, "fitted_parameters.csv"), row.names = FALSE)
write.csv(diagnostics$interpretation, file.path(output_dir, "diagnostics_interpretation.csv"), row.names = FALSE)
write.csv(diagnostics$model_inputs, file.path(output_dir, "diagnostics_model_inputs.csv"), row.names = FALSE)
diagnostics_text_path <- file.path(output_dir, "diagnostics_summary.txt")
writeLines(capture.output(print(diagnostics)), diagnostics_text_path)
message("Wrote ", diagnostics_text_path)

save_plot(
  plot_observed_vs_predicted(result),
  file.path(output_dir, "observed_vs_predicted.png")
)
save_plot(
  plot_residuals(result),
  file.path(output_dir, "residuals.png")
)
save_plot(
  plot_precipitation_timeseries(result),
  file.path(output_dir, "input_precipitation.png")
)
save_plot(
  plot_precipitation_effect(result$fit_with_precipitation),
  file.path(output_dir, "precipitation_effect.png")
)
save_plot(
  plot_model_comparison(result$comparison, metric = "AIC"),
  file.path(output_dir, "model_comparison_aic.png"),
  width = 6,
  height = 5
)

report <- generate_model_report(
  result,
  output_file = paste0(disease, "_model_report.html"),
  output_dir = file.path(output_dir, "report"),
  title = paste("Precipitation model diagnostics:", disease),
  render = TRUE
)
if (!is.na(report$report_html)) {
  message("Wrote ", report$report_html)
} else {
  message("Wrote report source ", report$report_rmd)
}

print(diagnostics)
message("Done. Outputs are in ", output_dir)
