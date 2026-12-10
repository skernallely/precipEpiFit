#' Launch the precipEpiFit Shiny app
#'
#' @param app_dir Directory containing the Shiny app. Defaults to the app bundled
#'   with the installed package, with a source-tree fallback for development.
#' @param ... Additional arguments passed to `shiny::runApp()`.
#'
#' @return The result of `shiny::runApp()`.
#' @export
launch_precip_epi_app <- function(app_dir = NULL, ...) {
  if (!requireNamespace("shiny", quietly = TRUE)) {
    stop("The Shiny app requires the 'shiny' package. Install it with install.packages('shiny').")
  }

  if (is.null(app_dir)) {
    app_dir <- system.file("app", package = "precipEpiFit")
    if (identical(app_dir, "")) {
      app_dir <- file.path(getwd(), "inst", "app")
    }
  }

  if (!dir.exists(app_dir)) {
    stop("Could not find Shiny app directory: ", app_dir)
  }

  shiny::runApp(appDir = app_dir, ...)
}
