#' Load an example case/precipitation dataset
#'
#' @param disease One of `influenza`, `lepto`, or `measles`.
#'
#' @return List with `cases`, `precipitation`, `parameters`, and `metadata` data frames.
#' @export
load_example_dataset <- function(disease) {
  disease <- match.arg(tolower(disease), list_supported_diseases())
  ext <- system.file("extdata", package = "precipEpiFit")
  if (identical(ext, "")) {
    candidates <- file.path(
      c(getwd(), dirname(getwd()), dirname(dirname(getwd()))),
      "inst",
      "extdata"
    )
    ext <- candidates[dir.exists(candidates)][1]
    if (is.na(ext)) ext <- file.path(getwd(), "inst", "extdata")
  }

  files <- list(
    cases = file.path(ext, paste0(disease, "_example_cases.csv")),
    precipitation = file.path(ext, paste0(disease, "_example_precipitation.csv")),
    parameters = file.path(ext, paste0(disease, "_example_parameters.csv")),
    metadata = file.path(ext, paste0(disease, "_example_metadata.csv"))
  )

  if (!all(file.exists(unlist(files)))) {
    stop("Example files are not installed. Check inst/extdata in the source package.")
  }

  list(
    cases = utils::read.csv(files$cases, stringsAsFactors = FALSE),
    precipitation = utils::read.csv(files$precipitation, stringsAsFactors = FALSE),
    parameters = utils::read.csv(files$parameters, stringsAsFactors = FALSE),
    metadata = utils::read.csv(files$metadata, stringsAsFactors = FALSE)
  )
}
