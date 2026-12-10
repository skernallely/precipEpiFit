#' Summarize model diagnostics and inputs
#'
#' @param result Result list from `run_precip_model_comparison()`.
#'
#' @return A list with overview, input summaries, comparison metrics, fitted parameters,
#'   and a short interpretation. The returned object has class `precip_epi_diagnostics`.
#' @export
summarize_model_diagnostics <- function(result) {
  .validate_workflow_result(result)

  fit_without <- result$fit_without_precipitation
  fit_with <- result$fit_with_precipitation
  aligned <- result$aligned_data
  comparison <- result$comparison

  period <- aligned$period
  disease <- fit_without$disease
  population <- fit_without$population
  precip_effect <- if ("precip_effect" %in% names(fit_with$parameters)) {
    unname(fit_with$parameters[["precip_effect"]])
  } else {
    NA_real_
  }

  without_row <- comparison[comparison$model == "without_precipitation", , drop = FALSE]
  with_row <- comparison[comparison$model == "with_precipitation", , drop = FALSE]

  delta_aic <- with_row$AIC - without_row$AIC
  delta_rmse <- with_row$RMSE - without_row$RMSE

  overview <- data.frame(
    disease = disease,
    population = population,
    observations = nrow(aligned),
    start_period = as.character(min(period, na.rm = TRUE)),
    end_period = as.character(max(period, na.rm = TRUE)),
    total_cases = sum(aligned$cases, na.rm = TRUE),
    mean_cases = mean(aligned$cases, na.rm = TRUE),
    mean_precipitation = mean(aligned$precipitation, na.rm = TRUE),
    precipitation_effect = precip_effect,
    precipitation_model_delta_AIC = delta_aic,
    precipitation_model_delta_RMSE = delta_rmse,
    precipitation_improved_AIC = isTRUE(delta_aic < 0),
    precipitation_improved_RMSE = isTRUE(delta_rmse < 0),
    stringsAsFactors = FALSE
  )

  input_summary <- data.frame(
    variable = c("cases", "precipitation"),
    n = c(sum(!is.na(aligned$cases)), sum(!is.na(aligned$precipitation))),
    missing = c(sum(is.na(aligned$cases)), sum(is.na(aligned$precipitation))),
    minimum = c(min(aligned$cases, na.rm = TRUE), min(aligned$precipitation, na.rm = TRUE)),
    median = c(stats::median(aligned$cases, na.rm = TRUE), stats::median(aligned$precipitation, na.rm = TRUE)),
    mean = c(mean(aligned$cases, na.rm = TRUE), mean(aligned$precipitation, na.rm = TRUE)),
    maximum = c(max(aligned$cases, na.rm = TRUE), max(aligned$precipitation, na.rm = TRUE)),
    total = c(sum(aligned$cases, na.rm = TRUE), sum(aligned$precipitation, na.rm = TRUE)),
    stringsAsFactors = FALSE
  )

  parameter_table <- rbind(
    .parameter_frame(fit_without, "without_precipitation"),
    .parameter_frame(fit_with, "with_precipitation")
  )

  interpretation <- data.frame(
    item = c("AIC", "RMSE", "precipitation_effect"),
    message = c(
      if (delta_aic < 0) {
        paste0("The precipitation model has lower AIC by ", round(abs(delta_aic), 2), ".")
      } else {
        paste0("The precipitation model does not improve AIC; delta AIC = ", round(delta_aic, 2), ".")
      },
      if (delta_rmse < 0) {
        paste0("The precipitation model reduces RMSE by ", round(abs(delta_rmse), 2), " cases.")
      } else {
        paste0("The precipitation model does not reduce RMSE; delta RMSE = ", round(delta_rmse, 2), ".")
      },
      if (is.na(precip_effect)) {
        "No precipitation-effect parameter was estimated."
      } else if (precip_effect > 0) {
        paste0("Estimated precipitation effect is positive: ", round(precip_effect, 4), ".")
      } else if (precip_effect < 0) {
        paste0("Estimated precipitation effect is negative: ", round(precip_effect, 4), ".")
      } else {
        "Estimated precipitation effect is approximately zero."
      }
    ),
    stringsAsFactors = FALSE
  )

  structure(
    list(
      overview = overview,
      input_summary = input_summary,
      comparison = comparison,
      parameters = parameter_table,
      interpretation = interpretation,
      model_inputs = aligned[, c("period", "cases", "precipitation", "t"), drop = FALSE]
    ),
    class = "precip_epi_diagnostics"
  )
}

#' @export
print.precip_epi_diagnostics <- function(x, ...) {
  cat("Model diagnostics summary\n")
  cat("=========================\n\n")

  overview <- x$overview[1, , drop = FALSE]
  cat("Disease: ", overview$disease, "\n", sep = "")
  cat("Population: ", format(overview$population, big.mark = ",", scientific = FALSE), "\n", sep = "")
  cat("Observations: ", overview$observations, "\n", sep = "")
  cat("Period: ", overview$start_period, " to ", overview$end_period, "\n", sep = "")
  cat("Total cases: ", format(overview$total_cases, big.mark = ",", scientific = FALSE), "\n\n", sep = "")

  cat("Input data summary\n")
  print(x$input_summary, row.names = FALSE)
  cat("\nModel comparison\n")
  print(x$comparison, row.names = FALSE)
  cat("\nFitted parameters\n")
  print(x$parameters, row.names = FALSE)
  cat("\nInterpretation\n")
  for (msg in x$interpretation$message) {
    cat("- ", msg, "\n", sep = "")
  }

  invisible(x)
}

.validate_workflow_result <- function(result) {
  required <- c("aligned_data", "fit_without_precipitation", "fit_with_precipitation", "comparison")
  if (!is.list(result) || !all(required %in% names(result))) {
    stop("result must be the list returned by run_precip_model_comparison()")
  }
  if (!all(c("period", "cases", "precipitation") %in% names(result$aligned_data))) {
    stop("result$aligned_data must contain period, cases, and precipitation columns")
  }
  invisible(TRUE)
}

.parameter_frame <- function(fit, model_label) {
  data.frame(
    model = model_label,
    parameter = names(fit$parameters),
    value = as.numeric(fit$parameters),
    stringsAsFactors = FALSE
  )
}
