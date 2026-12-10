# Deploy precipEpiFit to shinyapps.io.
#
# Before running this script, configure your shinyapps.io account once:
# rsconnect::setAccountInfo(
#   name = "YOUR-SHINYAPPS-ACCOUNT",
#   token = "YOUR-TOKEN",
#   secret = "YOUR-SECRET"
# )
#
# Then run from the repository root:
# Rscript scripts/deploy_shinyapps.R

if (!requireNamespace("rsconnect", quietly = TRUE)) {
  stop("Install rsconnect first with install.packages('rsconnect').")
}

if (!file.exists("app.R") || !dir.exists("R") || !dir.exists(file.path("inst", "extdata"))) {
  stop("Run this script from the precipEpiFit repository/package root.")
}

# Keep old local check/build artifacts out of the deployment bundle.
unlink("precipEpiFit.Rcheck", recursive = TRUE, force = TRUE)
unlink(list.files(pattern = "[.]tar[.]gz$"), force = TRUE)

files <- rsconnect::listDeploymentFiles(".")
message("Deploying ", length(files), " files to shinyapps.io")
if (any(grepl("Rcheck|[.]tar[.]gz$", files))) {
  stop("Deployment bundle still contains R CMD check/build artifacts. Check .rscignore.")
}

rsconnect::deployApp(
  appDir = ".",
  appFiles = files,
  appName = "precipEpiFit",
  appTitle = "precipEpiFit",
  forceUpdate = TRUE
)
