test_that("diagnostics summarize model inputs and comparison", {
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
    population = 100000,
    use_precipitation = FALSE,
    data = aligned,
    fitted = fitted,
    parameters = c(beta = 0.2, gamma = 0.1, reporting_rate = 0.5),
    logLik = -10,
    AIC = 30,
    BIC = 32
  )
  fit_with <- fit_without
  fit_with$use_precipitation <- TRUE
  fit_with$parameters <- c(beta = 0.2, gamma = 0.1, reporting_rate = 0.5, precip_effect = 0.3)
  fit_with$AIC <- 28
  fit_with$BIC <- 31

  result <- list(
    aligned_data = aligned,
    fit_without_precipitation = fit_without,
    fit_with_precipitation = fit_with,
    comparison = compare_precip_models(fit_without, fit_with)
  )

  diagnostics <- summarize_model_diagnostics(result)

  expect_s3_class(diagnostics, "precip_epi_diagnostics")
  expect_true(all(c("overview", "input_summary", "comparison", "parameters", "interpretation", "model_inputs") %in% names(diagnostics)))
  expect_equal(diagnostics$overview$disease, "lepto")
  expect_equal(diagnostics$overview$observations, 3)
  expect_equal(diagnostics$overview$total_cases, 45)
  expect_equal(diagnostics$overview$precipitation_effect, 0.3)
  expect_true(diagnostics$overview$precipitation_improved_AIC)
  expect_equal(nrow(diagnostics$input_summary), 2)
  expect_equal(nrow(diagnostics$model_inputs), 3)
})
