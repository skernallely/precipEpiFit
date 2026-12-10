#' Validate case data
#'
#' @param data Data frame containing case observations.
#' @param date_col Name of date column.
#' @param case_col Name of case-count column.
#'
#' @return Standardized data frame with columns `date` and `cases` plus all original columns.
#' @export
validate_case_data <- function(data, date_col = "date", case_col = "cases") {
  if (!is.data.frame(data)) stop("case data must be a data.frame")
  missing_cols <- setdiff(c(date_col, case_col), names(data))
  if (length(missing_cols) > 0) stop("case data missing columns: ", paste(missing_cols, collapse = ", "))

  out <- data
  out$date <- as.Date(out[[date_col]])
  out$cases <- suppressWarnings(as.numeric(out[[case_col]]))

  if (any(is.na(out$date))) stop("case date column contains values that cannot be parsed as Date")
  if (any(is.na(out$cases))) stop("case column contains non-numeric or missing values")
  if (any(out$cases < 0)) stop("case counts must be non-negative")

  out[order(out$date), , drop = FALSE]
}

#' Validate precipitation data
#'
#' @param data Data frame containing precipitation observations.
#' @param date_col Name of date column.
#' @param precip_col Name of precipitation column.
#'
#' @return Standardized data frame with columns `date` and `precipitation` plus all original columns.
#' @export
validate_precip_data <- function(data, date_col = "date", precip_col = "precipitation") {
  if (!is.data.frame(data)) stop("precipitation data must be a data.frame")
  missing_cols <- setdiff(c(date_col, precip_col), names(data))
  if (length(missing_cols) > 0) stop("precipitation data missing columns: ", paste(missing_cols, collapse = ", "))

  out <- data
  out$date <- as.Date(out[[date_col]])
  out$precipitation <- suppressWarnings(as.numeric(out[[precip_col]]))

  if (any(is.na(out$date))) stop("precipitation date column contains values that cannot be parsed as Date")
  if (any(is.na(out$precipitation))) stop("precipitation column contains non-numeric or missing values")
  if (any(out$precipitation < 0)) warning("precipitation contains negative values; verify units/anomalies")

  out[order(out$date), , drop = FALSE]
}
