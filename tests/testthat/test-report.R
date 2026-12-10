test_that("report generator writes Rmd, data artifacts, and plots", {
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

  output_dir <- tempfile("report-test-")
  report <- generate_model_report(
    result,
    output_file = "test_report.html",
    output_dir = output_dir,
    title = "Test report",
    render = FALSE
  )

  expect_s3_class(report, "precip_epi_report")
  expect_true(file.exists(report$report_rmd))
  expect_true(file.exists(report$overview_csv))
  expect_true(file.exists(report$comparison_csv))
  expect_true(file.exists(report$model_inputs_csv))
  expect_true(file.exists(report$observed_vs_predicted_png))
  expect_true(file.exists(report$input_precipitation_png))

  rmd <- readLines(report$report_rmd, warn = FALSE)
  expect_true(any(grepl("Precipitation data entered", rmd, fixed = TRUE)))
  expect_true(any(grepl("Model comparison diagnostics", rmd, fixed = TRUE)))
})
