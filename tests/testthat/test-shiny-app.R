test_that("Shiny app files are present", {
  app_file <- system.file("app", "app.R", package = "precipEpiFit")
  if (identical(app_file, "")) {
    app_file <- file.path("..", "..", "inst", "app", "app.R")
  }
  if (!file.exists(app_file)) {
    app_file <- file.path("inst", "app", "app.R")
  }
  expect_true(file.exists(app_file))
})

test_that("launch function validates app directory", {
  testthat::skip_if_not_installed("shiny")
  expect_error(
    launch_precip_epi_app(app_dir = tempfile("missing-app-dir-")),
    "Could not find Shiny app directory"
  )
})
