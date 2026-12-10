# Shinyapps.io entry point for precipEpiFit.
# Deploy this app from the repository/package root with:
# rsconnect::deployApp(appDir = ".", appName = "precipEpiFit")

# Explicit package references help rsconnect detect app dependencies.
library(shiny)
requireNamespace("ggplot2", quietly = TRUE)
requireNamespace("dplyr", quietly = TRUE)
requireNamespace("lubridate", quietly = TRUE)
requireNamespace("rmarkdown", quietly = TRUE)
requireNamespace("rlang", quietly = TRUE)

app <- source(file.path("inst", "app", "app.R"), local = TRUE)$value
app
