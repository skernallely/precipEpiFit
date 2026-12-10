#' Align case and precipitation time series
#'
#' @param case_data Case data frame.
#' @param precip_data Precipitation data frame.
#' @param case_date_col Case date column.
#' @param case_col Case-count column.
#' @param precip_date_col Precipitation date column.
#' @param precip_col Precipitation column.
#' @param interval Target interval: `day`, `week`, `month`, or `year`.
#' @param precip_aggregation Aggregation for precipitation within interval: `sum` or `mean`.
#'
#' @return Data frame with one row per aligned time period.
#' @export
align_case_precip_data <- function(case_data,
                                   precip_data,
                                   case_date_col = "date",
                                   case_col = "cases",
                                   precip_date_col = "date",
                                   precip_col = "precipitation",
                                   interval = c("day", "week", "month", "year"),
                                   precip_aggregation = c("sum", "mean")) {
  interval <- match.arg(interval)
  precip_aggregation <- match.arg(precip_aggregation)
  requireNamespace("dplyr", quietly = TRUE)
  requireNamespace("lubridate", quietly = TRUE)

  cases <- validate_case_data(case_data, case_date_col, case_col)
  precip <- validate_precip_data(precip_data, precip_date_col, precip_col)

  floor_period <- function(x) {
    switch(
      interval,
      day = as.Date(x),
      week = lubridate::floor_date(as.Date(x), unit = "week"),
      month = lubridate::floor_date(as.Date(x), unit = "month"),
      year = lubridate::floor_date(as.Date(x), unit = "year")
    )
  }

  case_period <- cases |>
    dplyr::mutate(period = floor_period(.data$date)) |>
    dplyr::group_by(.data$period) |>
    dplyr::summarise(cases = sum(.data$cases, na.rm = TRUE), .groups = "drop")

  precip_period <- precip |>
    dplyr::mutate(period = floor_period(.data$date)) |>
    dplyr::group_by(.data$period) |>
    dplyr::summarise(
      precipitation = if (precip_aggregation == "sum") sum(.data$precipitation, na.rm = TRUE) else mean(.data$precipitation, na.rm = TRUE),
      .groups = "drop"
    )

  dplyr::full_join(case_period, precip_period, by = "period") |>
    dplyr::arrange(.data$period) |>
    dplyr::mutate(
      cases = ifelse(is.na(.data$cases), 0, .data$cases),
      precipitation = ifelse(is.na(.data$precipitation), mean(.data$precipitation, na.rm = TRUE), .data$precipitation),
      t = dplyr::row_number()
    )
}
