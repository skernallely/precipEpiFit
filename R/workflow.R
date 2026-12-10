#' Run the full precipitation model comparison workflow
#'
#' @param case_data Case data frame.
#' @param precip_data Precipitation data frame.
#' @param disease Disease identifier.
#' @param population Population size.
#' @param interval Target time interval.
#' @param case_date_col Case date column.
#' @param case_col Case-count column.
#' @param precip_date_col Precipitation date column.
#' @param precip_col Precipitation column.
#'
#' @return List containing aligned data, fitted models, and comparison metrics.
#' @export
run_precip_model_comparison <- function(case_data,
                                        precip_data,
                                        disease = "lepto",
                                        population = 100000,
                                        interval = "month",
                                        case_date_col = "date",
                                        case_col = "cases",
                                        precip_date_col = "date",
                                        precip_col = "precipitation") {
  aligned <- align_case_precip_data(
    case_data = case_data,
    precip_data = precip_data,
    case_date_col = case_date_col,
    case_col = case_col,
    precip_date_col = precip_date_col,
    precip_col = precip_col,
    interval = interval
  )

  fit_without <- fit_compartment_model(
    disease = disease,
    data = aligned,
    population = population,
    use_precipitation = FALSE
  )

  fit_with <- fit_compartment_model(
    disease = disease,
    data = aligned,
    population = population,
    use_precipitation = TRUE
  )

  list(
    aligned_data = aligned,
    fit_without_precipitation = fit_without,
    fit_with_precipitation = fit_with,
    comparison = compare_precip_models(fit_without, fit_with)
  )
}
