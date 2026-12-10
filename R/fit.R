#' Fit a compartmental model by maximum likelihood
#'
#' @param disease Disease identifier.
#' @param data Aligned data frame with `cases`, `precipitation`, and `period`.
#' @param population Population size.
#' @param use_precipitation Whether to include precipitation-modified transmission.
#'
#' @return A fitted model object as a list.
#' @export
fit_compartment_model <- function(disease,
                                  data,
                                  population = 100000,
                                  use_precipitation = FALSE) {
  disease <- match.arg(tolower(disease), list_supported_diseases())
  defaults <- get_disease_defaults(disease)$parameters
  fit_params <- defaults$parameter
  if (!use_precipitation) fit_params <- setdiff(fit_params, "precip_effect")
  fit_params <- setdiff(fit_params, "precip_lag")
  starts <- stats::setNames(defaults$start[match(fit_params, defaults$parameter)], fit_params)
  lower <- stats::setNames(defaults$lower[match(fit_params, defaults$parameter)], fit_params)
  upper <- stats::setNames(defaults$upper[match(fit_params, defaults$parameter)], fit_params)

  # Use a simple log transform for strictly positive parameters, and logit-like bounds via L-BFGS-B.
  objective <- function(par) {
    names(par) <- fit_params
    sim <- try(simulate_compartment_model(
      disease = disease,
      parameters = par,
      data = data,
      population = population,
      use_precipitation = use_precipitation
    ), silent = TRUE)
    if (inherits(sim, "try-error")) return(1e12)
    mu <- pmax(sim$expected_cases, 1e-6)
    y <- pmax(data$cases, 0)
    -sum(stats::dpois(y, lambda = mu, log = TRUE))
  }

  opt <- stats::optim(
    par = starts,
    fn = objective,
    method = "L-BFGS-B",
    lower = lower,
    upper = upper,
    control = list(maxit = 500)
  )

  fitted_sim <- simulate_compartment_model(
    disease = disease,
    parameters = opt$par,
    data = data,
    population = population,
    use_precipitation = use_precipitation
  )

  loglik <- -opt$value
  k <- length(opt$par)
  n <- nrow(data)

  structure(
    list(
      disease = disease,
      use_precipitation = use_precipitation,
      population = population,
      parameters = opt$par,
      convergence = opt$convergence,
      objective = opt$value,
      logLik = loglik,
      AIC = 2 * k - 2 * loglik,
      BIC = log(n) * k - 2 * loglik,
      fitted = fitted_sim,
      data = data
    ),
    class = "precip_epi_fit"
  )
}
