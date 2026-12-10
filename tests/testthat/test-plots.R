test_that("plotting functions validate workflow result shape", {
  testthat::skip_if_not_installed("ggplot2")

  aligned <- data.frame(
    period = as.Date(c("2020-01-01", "2020-02-01", "2020-03-01")),
    cases = c(10, 20, 15),
    precipitation = c(100, 50, 75),
    t = 1:3
  )

  fitted <- data.frame(
    period = aligned$period,
    t = 1:3,
    expected_cases = c(9, 19, 14),
    precipitation = aligned$precipitation,
    beta_t = c(0.2, 0.25, 0.22)
  )

  fit_without <- list(
    disease = "lepto",
    use_precipitation = FALSE,
    data = aligned,
    fitted = fitted,
    logLik = -10,
    AIC = 30,
    BIC = 32
  )
  fit_with <- fit_without
  fit_with$use_precipitation <- TRUE
  fit_with$AIC <- 28
  fit_with$BIC <- 31

  result <- list(
    aligned_data = aligned,
    fit_without_precipitation = fit_without,
    fit_with_precipitation = fit_with,
    comparison = compare_precip_models(fit_without, fit_with)
  )

  expect_s3_class(plot_observed_vs_predicted(result), "ggplot")
  expect_s3_class(plot_residuals(result), "ggplot")
  expect_s3_class(plot_precipitation_timeseries(result), "ggplot")
  expect_s3_class(plot_precipitation_effect(fit_with), "ggplot")
  expect_s3_class(plot_model_comparison(result$comparison, "AIC"), "ggplot")
})
