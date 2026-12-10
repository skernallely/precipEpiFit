#' Compare models with and without precipitation forcing
#'
#' @param fit_without Fit object from `fit_compartment_model(use_precipitation = FALSE)`.
#' @param fit_with Fit object from `fit_compartment_model(use_precipitation = TRUE)`.
#'
#' @return Data frame of comparison metrics.
#' @export
compare_precip_models <- function(fit_without, fit_with) {
  metric_row <- function(fit, label) {
    observed <- fit$data$cases
    predicted <- fit$fitted$expected_cases
    data.frame(
      model = label,
      disease = fit$disease,
      use_precipitation = fit$use_precipitation,
      logLik = fit$logLik,
      AIC = fit$AIC,
      BIC = fit$BIC,
      RMSE = sqrt(mean((observed - predicted)^2, na.rm = TRUE)),
      MAE = mean(abs(observed - predicted), na.rm = TRUE),
      correlation = suppressWarnings(stats::cor(observed, predicted, use = "complete.obs")),
      stringsAsFactors = FALSE
    )
  }

  out <- rbind(
    metric_row(fit_without, "without_precipitation"),
    metric_row(fit_with, "with_precipitation")
  )
  out$delta_AIC_vs_without <- out$AIC - out$AIC[out$model == "without_precipitation"]
  out$delta_RMSE_vs_without <- out$RMSE - out$RMSE[out$model == "without_precipitation"]
  out
}
