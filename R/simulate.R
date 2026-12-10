#' Simulate a compartmental model
#'
#' @param disease Disease identifier.
#' @param parameters Named numeric vector/list of parameters.
#' @param data Aligned data with `cases` and `precipitation` columns.
#' @param population Population size.
#' @param use_precipitation Whether to modify transmission by precipitation.
#'
#' @return Data frame of simulated compartments and expected reported cases.
#' @export
simulate_compartment_model <- function(disease,
                                       parameters,
                                       data,
                                       population = 100000,
                                       use_precipitation = FALSE) {
  disease <- match.arg(tolower(disease), list_supported_diseases())
  params <- unlist(parameters)
  n <- nrow(data)
  if (n < 2) stop("data must contain at least two time points")

  precip <- if ("precipitation" %in% names(data)) data$precipitation else rep(0, n)
  precip_z <- as.numeric(scale(precip))
  precip_z[is.na(precip_z)] <- 0
  theta <- if (use_precipitation && "precip_effect" %in% names(params)) params[["precip_effect"]] else 0
  beta_t <- params[["beta"]] * exp(theta * precip_z)
  beta_t <- pmin(pmax(beta_t, 1e-8), 100)

  reporting_rate <- if ("reporting_rate" %in% names(params)) params[["reporting_rate"]] else 1
  gamma <- params[["gamma"]]

  S <- E <- I <- R <- incidence <- numeric(n)
  I[1] <- max(1, .param_value(params, "initial_infected", 1))
  R[1] <- .param_value(params, "initial_recovered", 0)

  if (disease == "measles") {
    E[1] <- .param_value(params, "initial_exposed", 0)
    S[1] <- population - E[1] - I[1] - R[1]
    sigma <- params[["sigma"]]
    for (t in seq_len(n - 1)) {
      new_exposed <- min(beta_t[t] * S[t] * I[t] / population, S[t])
      new_infectious <- min(sigma * E[t], E[t] + new_exposed)
      new_recovered <- min(gamma * I[t], I[t] + new_infectious)
      S[t + 1] <- S[t] - new_exposed
      E[t + 1] <- E[t] + new_exposed - new_infectious
      I[t + 1] <- I[t] + new_infectious - new_recovered
      R[t + 1] <- R[t] + new_recovered
      incidence[t + 1] <- new_infectious
    }
  } else {
    S[1] <- population - I[1] - R[1]
    omega <- if (disease == "influenza") .param_value(params, "omega", 0) else 0
    for (t in seq_len(n - 1)) {
      new_infections <- min(beta_t[t] * S[t] * I[t] / population, S[t])
      new_recovered <- min(gamma * I[t], I[t] + new_infections)
      waned <- min(omega * R[t], R[t])
      S[t + 1] <- S[t] - new_infections + waned
      I[t + 1] <- I[t] + new_infections - new_recovered
      R[t + 1] <- R[t] + new_recovered - waned
      incidence[t + 1] <- new_infections
    }
  }

  period <- if ("period" %in% names(data)) data$period else seq_len(n)

  data.frame(
    period = period,
    t = seq_len(n),
    susceptible = S,
    exposed = if (disease == "measles") E else NA_real_,
    infected = I,
    recovered = R,
    beta_t = beta_t,
    incidence = incidence,
    expected_cases = pmax(reporting_rate * incidence, 1e-8),
    precipitation = precip,
    precipitation_z = precip_z
  )
}

.param_value <- function(params, name, default) {
  if (!name %in% names(params)) return(default)
  value <- params[[name]]
  if (is.null(value) || length(value) == 0 || is.na(value)) default else value
}

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0) y else x
}
