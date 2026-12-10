#' Generate an HTML diagnostics report for a fitted workflow result
#'
#' @param result Result list from `run_precip_model_comparison()`.
#' @param output_file Name of the HTML report file.
#' @param output_dir Directory where report artifacts should be written.
#' @param title Report title.
#' @param render Whether to render the R Markdown file to HTML. If `FALSE`, only
#'   report artifacts and the `.Rmd` file are written.
#' @param overwrite Whether to overwrite an existing output file.
#'
#' @return A list of generated artifact paths.
#' @export
generate_model_report <- function(result,
                                  output_file = "model_report.html",
                                  output_dir = tempdir(),
                                  title = NULL,
                                  render = TRUE,
                                  overwrite = TRUE) {
  .validate_workflow_result(result)

  if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)
  output_dir <- normalizePath(output_dir, winslash = "/", mustWork = TRUE)

  if (is.null(title)) {
    title <- paste("Precipitation model diagnostics:", result$fit_without_precipitation$disease)
  }

  diagnostics <- summarize_model_diagnostics(result)
  paths <- .write_report_artifacts(result, diagnostics, output_dir)
  rmd_path <- file.path(output_dir, "model_report.Rmd")
  html_path <- file.path(output_dir, output_file)

  if (file.exists(html_path) && !overwrite) {
    stop("Output file already exists and overwrite = FALSE: ", html_path)
  }

  .write_report_rmd(
    rmd_path = rmd_path,
    title = title,
    artifact_paths = paths,
    output_file = output_file
  )

  rendered <- NA_character_
  if (isTRUE(render)) {
    if (!requireNamespace("rmarkdown", quietly = TRUE)) {
      warning("Package 'rmarkdown' is not installed; wrote Rmd and artifacts but did not render HTML.")
    } else {
      rendered <- rmarkdown::render(
        input = rmd_path,
        output_file = basename(output_file),
        output_dir = output_dir,
        quiet = TRUE,
        envir = new.env(parent = baseenv())
      )
      rendered <- normalizePath(rendered, winslash = "/", mustWork = TRUE)
    }
  }

  structure(
    c(
      list(
        report_html = rendered,
        report_rmd = normalizePath(rmd_path, winslash = "/", mustWork = TRUE),
        output_dir = output_dir
      ),
      paths
    ),
    class = "precip_epi_report"
  )
}

.write_report_artifacts <- function(result, diagnostics, output_dir) {
  data_dir <- file.path(output_dir, "data")
  plot_dir <- file.path(output_dir, "plots")
  dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)

  paths <- list(
    overview_csv = file.path(data_dir, "diagnostics_overview.csv"),
    input_summary_csv = file.path(data_dir, "input_summary.csv"),
    comparison_csv = file.path(data_dir, "model_comparison.csv"),
    parameters_csv = file.path(data_dir, "fitted_parameters.csv"),
    interpretation_csv = file.path(data_dir, "diagnostics_interpretation.csv"),
    model_inputs_csv = file.path(data_dir, "aligned_model_inputs.csv"),
    fitted_without_csv = file.path(data_dir, "fitted_without_precipitation.csv"),
    fitted_with_csv = file.path(data_dir, "fitted_with_precipitation.csv"),
    diagnostics_txt = file.path(data_dir, "diagnostics_summary.txt"),
    observed_vs_predicted_png = file.path(plot_dir, "observed_vs_predicted.png"),
    residuals_png = file.path(plot_dir, "residuals.png"),
    input_precipitation_png = file.path(plot_dir, "input_precipitation.png"),
    precipitation_effect_png = file.path(plot_dir, "precipitation_effect.png"),
    model_comparison_aic_png = file.path(plot_dir, "model_comparison_aic.png")
  )

  utils::write.csv(diagnostics$overview, paths$overview_csv, row.names = FALSE)
  utils::write.csv(diagnostics$input_summary, paths$input_summary_csv, row.names = FALSE)
  utils::write.csv(diagnostics$comparison, paths$comparison_csv, row.names = FALSE)
  utils::write.csv(diagnostics$parameters, paths$parameters_csv, row.names = FALSE)
  utils::write.csv(diagnostics$interpretation, paths$interpretation_csv, row.names = FALSE)
  utils::write.csv(diagnostics$model_inputs, paths$model_inputs_csv, row.names = FALSE)
  utils::write.csv(result$fit_without_precipitation$fitted, paths$fitted_without_csv, row.names = FALSE)
  utils::write.csv(result$fit_with_precipitation$fitted, paths$fitted_with_csv, row.names = FALSE)
  writeLines(utils::capture.output(print(diagnostics)), paths$diagnostics_txt)

  if (requireNamespace("ggplot2", quietly = TRUE)) {
    ggplot2::ggsave(paths$observed_vs_predicted_png, plot_observed_vs_predicted(result), width = 9, height = 5, dpi = 300)
    ggplot2::ggsave(paths$residuals_png, plot_residuals(result), width = 9, height = 5, dpi = 300)
    ggplot2::ggsave(paths$input_precipitation_png, plot_precipitation_timeseries(result), width = 9, height = 5, dpi = 300)
    ggplot2::ggsave(paths$precipitation_effect_png, plot_precipitation_effect(result$fit_with_precipitation), width = 9, height = 5, dpi = 300)
    ggplot2::ggsave(paths$model_comparison_aic_png, plot_model_comparison(result$comparison, metric = "AIC"), width = 6, height = 5, dpi = 300)
  } else {
    warning("Package 'ggplot2' is not installed; report plots were not written.")
  }

  lapply(paths, normalizePath, winslash = "/", mustWork = FALSE)
}

.write_report_rmd <- function(rmd_path, title, artifact_paths, output_file) {
  rel <- function(path) utils::URLencode(.relative_path(path, dirname(rmd_path)), reserved = FALSE)
  q <- function(path) paste0('"', rel(path), '"')

  lines <- c(
    "---",
    paste0("title: ", .yaml_quote(title)),
    "output:",
    "  html_document:",
    "    toc: true",
    "    toc_depth: 2",
    "    theme: flatly",
    "---",
    "",
    "```{r setup, include=FALSE}",
    "knitr::opts_chunk$set(echo = FALSE, warning = FALSE, message = FALSE)",
    "read_csv <- function(path) utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)",
    "show_table <- function(x) {",
    "  if (requireNamespace('knitr', quietly = TRUE)) knitr::kable(x) else print(x)",
    "}",
    "```",
    "",
    "# Summary",
    "",
    paste0("```{r overview}\noverview <- read_csv(", q(artifact_paths$overview_csv), ")\nshow_table(overview)\n```"),
    "",
    "# Plain-language interpretation",
    "",
    paste0("```{r interpretation}\ninterpretation <- read_csv(", q(artifact_paths$interpretation_csv), ")\nfor (msg in interpretation$message) cat('- ', msg, '\\n', sep = '')\n```"),
    "",
    "# Model inputs",
    "",
    "## Input data summary",
    "",
    paste0("```{r input-summary}\ninput_summary <- read_csv(", q(artifact_paths$input_summary_csv), ")\nshow_table(input_summary)\n```"),
    "",
    "## Precipitation data entered",
    "",
    paste0("![](", rel(artifact_paths$input_precipitation_png), ")"),
    "",
    "## Aligned model inputs",
    "",
    paste0("```{r model-inputs}\nmodel_inputs <- read_csv(", q(artifact_paths$model_inputs_csv), ")\nshow_table(utils::head(model_inputs, 20))\n```"),
    "",
    "# Model comparison diagnostics",
    "",
    paste0("```{r comparison}\ncomparison <- read_csv(", q(artifact_paths$comparison_csv), ")\nshow_table(comparison)\n```"),
    "",
    paste0("![](", rel(artifact_paths$model_comparison_aic_png), ")"),
    "",
    "# Fitted parameters",
    "",
    paste0("```{r parameters}\nparameters <- read_csv(", q(artifact_paths$parameters_csv), ")\nshow_table(parameters)\n```"),
    "",
    "# Diagnostic plots",
    "",
    "## Observed vs predicted cases",
    "",
    paste0("![](", rel(artifact_paths$observed_vs_predicted_png), ")"),
    "",
    "## Residuals",
    "",
    paste0("![](", rel(artifact_paths$residuals_png), ")"),
    "",
    "## Precipitation effect",
    "",
    paste0("![](", rel(artifact_paths$precipitation_effect_png), ")"),
    "",
    "# Artifact files",
    "",
    "The report generator also wrote CSV and text artifacts in the `data/` folder next to this report.",
    "",
    paste0("HTML output target: `", output_file, "`")
  )

  writeLines(lines, rmd_path)
  invisible(rmd_path)
}

.relative_path <- function(path, start) {
  path <- normalizePath(path, winslash = "/", mustWork = FALSE)
  start <- normalizePath(start, winslash = "/", mustWork = TRUE)
  prefix <- paste0(start, "/")
  if (startsWith(path, prefix)) {
    substring(path, nchar(prefix) + 1)
  } else {
    path
  }
}

.yaml_quote <- function(x) {
  paste0('"', gsub('"', '\\"', x, fixed = TRUE), '"')
}
