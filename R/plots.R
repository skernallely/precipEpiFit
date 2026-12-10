#' Plot observed and predicted cases from a model comparison result
#'
#' @param result Result list from `run_precip_model_comparison()`.
#'
#' @return A ggplot object.
#' @export
plot_observed_vs_predicted <- function(result) {
  requireNamespace("ggplot2", quietly = TRUE)

  plot_data <- .model_overlay_data(result)

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$period)) +
    ggplot2::geom_line(ggplot2::aes(y = .data$observed, color = "observed"), linewidth = 0.9) +
    ggplot2::geom_point(ggplot2::aes(y = .data$observed, color = "observed"), size = 1.8) +
    ggplot2::geom_line(ggplot2::aes(y = .data$predicted, color = .data$model), linewidth = 0.9) +
    ggplot2::scale_color_manual(
      values = c(
        observed = "black",
        without_precipitation = "#2c7fb8",
        with_precipitation = "#d95f0e"
      ),
      name = "Series"
    ) +
    ggplot2::labs(
      title = "Observed vs predicted cases",
      x = "Time",
      y = "Cases"
    ) +
    ggplot2::theme_minimal()
}

#' Plot precipitation data over time
#'
#' @param result_or_data Result list from `run_precip_model_comparison()` or a data frame
#'   with `period`/`date` and `precipitation` columns.
#'
#' @return A ggplot object.
#' @export
plot_precipitation_timeseries <- function(result_or_data) {
  requireNamespace("ggplot2", quietly = TRUE)

  if (is.list(result_or_data) && "aligned_data" %in% names(result_or_data)) {
    plot_data <- result_or_data$aligned_data
  } else if (is.data.frame(result_or_data)) {
    plot_data <- result_or_data
  } else {
    stop("result_or_data must be a workflow result or a data frame")
  }

  if (!"precipitation" %in% names(plot_data)) {
    stop("data must contain a precipitation column")
  }
  if (!"period" %in% names(plot_data)) {
    if ("date" %in% names(plot_data)) {
      plot_data$period <- as.Date(plot_data$date)
    } else {
      plot_data$period <- seq_len(nrow(plot_data))
    }
  }

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$period, y = .data$precipitation)) +
    ggplot2::geom_col(fill = "#2b8cbe", alpha = 0.75) +
    ggplot2::geom_line(color = "#045a8d", linewidth = 0.7) +
    ggplot2::labs(
      title = "Input precipitation data",
      x = "Time",
      y = "Precipitation"
    ) +
    ggplot2::theme_minimal()
}

#' Plot precipitation and fitted transmission multiplier
#'
#' @param fit Fit object from `fit_compartment_model()`.
#'
#' @return A ggplot object.
#' @export
plot_precipitation_effect <- function(fit) {
  requireNamespace("ggplot2", quietly = TRUE)

  fitted <- fit$fitted
  if (is.null(fitted) || !all(c("period", "precipitation", "beta_t") %in% names(fitted))) {
    stop("fit must contain fitted data with period, precipitation, and beta_t columns")
  }

  beta_multiplier <- fitted$beta_t / stats::median(fitted$beta_t, na.rm = TRUE)
  precip_scaled <- as.numeric(scale(fitted$precipitation))
  precip_scaled[is.na(precip_scaled)] <- 0

  plot_data <- data.frame(
    period = fitted$period,
    standardized_precipitation = precip_scaled,
    beta_multiplier = beta_multiplier
  )

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$period)) +
    ggplot2::geom_col(
      ggplot2::aes(y = .data$standardized_precipitation, fill = "standardized precipitation"),
      alpha = 0.45
    ) +
    ggplot2::geom_line(
      ggplot2::aes(y = .data$beta_multiplier, color = "relative beta_t"),
      linewidth = 1
    ) +
    ggplot2::scale_fill_manual(values = c("standardized precipitation" = "#74a9cf"), name = NULL) +
    ggplot2::scale_color_manual(values = c("relative beta_t" = "#d95f0e"), name = NULL) +
    ggplot2::labs(
      title = "Precipitation and fitted transmission multiplier",
      subtitle = "Precipitation is standardized; beta_t is divided by its median",
      x = "Time",
      y = "Scaled value"
    ) +
    ggplot2::theme_minimal()
}

#' Plot model residuals over time
#'
#' @param result Result list from `run_precip_model_comparison()`.
#'
#' @return A ggplot object.
#' @export
plot_residuals <- function(result) {
  requireNamespace("ggplot2", quietly = TRUE)

  plot_data <- .model_overlay_data(result)
  plot_data$residual <- plot_data$observed - plot_data$predicted

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$period, y = .data$residual, color = .data$model)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
    ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::geom_point(size = 1.6) +
    ggplot2::scale_color_manual(
      values = c(without_precipitation = "#2c7fb8", with_precipitation = "#d95f0e"),
      name = "Model"
    ) +
    ggplot2::labs(
      title = "Residuals over time",
      x = "Time",
      y = "Observed - predicted cases"
    ) +
    ggplot2::theme_minimal()
}

#' Plot model comparison metrics
#'
#' @param comparison Comparison data frame from `compare_precip_models()`.
#' @param metric Metric to plot. One of `AIC`, `BIC`, `RMSE`, `MAE`, or `logLik`.
#'
#' @return A ggplot object.
#' @export
plot_model_comparison <- function(comparison, metric = c("AIC", "BIC", "RMSE", "MAE", "logLik")) {
  requireNamespace("ggplot2", quietly = TRUE)

  metric <- match.arg(metric)
  if (!is.data.frame(comparison)) stop("comparison must be a data frame")
  if (!all(c("model", metric) %in% names(comparison))) {
    stop("comparison must contain model and ", metric, " columns")
  }

  plot_data <- comparison[, c("model", metric), drop = FALSE]
  names(plot_data) <- c("model", "value")

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$model, y = .data$value, fill = .data$model)) +
    ggplot2::geom_col(width = 0.65) +
    ggplot2::scale_fill_manual(
      values = c(without_precipitation = "#2c7fb8", with_precipitation = "#d95f0e"),
      guide = "none"
    ) +
    ggplot2::labs(
      title = paste("Model comparison:", metric),
      x = NULL,
      y = metric
    ) +
    ggplot2::theme_minimal() +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 20, hjust = 1))
}

.model_overlay_data <- function(result) {
  if (!is.list(result) || is.null(result$fit_without_precipitation) || is.null(result$fit_with_precipitation)) {
    stop("result must be the list returned by run_precip_model_comparison()")
  }

  make_model_data <- function(fit, label) {
    data.frame(
      period = fit$data$period,
      observed = fit$data$cases,
      predicted = fit$fitted$expected_cases,
      model = label,
      stringsAsFactors = FALSE
    )
  }

  rbind(
    make_model_data(result$fit_without_precipitation, "without_precipitation"),
    make_model_data(result$fit_with_precipitation, "with_precipitation")
  )
}
