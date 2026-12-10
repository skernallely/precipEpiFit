#' List supported diseases
#'
#' @return Character vector of disease identifiers supported by the package.
#' @export
list_supported_diseases <- function() {
  c("influenza", "lepto", "measles")
}

#' Get disease-specific model defaults
#'
#' @param disease One of `influenza`, `lepto`, or `measles`.
#'
#' @return A list describing model type, parameter starts/bounds, and notes.
#' @export
get_disease_defaults <- function(disease) {
  disease <- match.arg(tolower(disease), list_supported_diseases())

  defaults <- list(
    influenza = list(
      disease = "influenza",
      model = "SIRS",
      compartments = c("S", "I", "R"),
      parameters = data.frame(
        parameter = c("beta", "gamma", "omega", "reporting_rate", "initial_infected", "precip_effect"),
        start = c(0.65, 1 / 4, 1 / 180, 0.10, 25, 0),
        lower = c(0.05, 1 / 10, 0, 0.001, 1, -2),
        upper = c(3.00, 1, 1 / 30, 1, 10000, 2),
        unit = c("per time step", "per time step", "per time step", "proportion", "persons", "log multiplier per 1 SD precipitation"),
        stringsAsFactors = FALSE
      ),
      notes = "SIRS model for acute respiratory infection with waning immunity. Precipitation is treated as an optional exploratory environmental forcing term."
    ),
    lepto = list(
      disease = "lepto",
      model = "SIR_env",
      compartments = c("S", "I", "R"),
      parameters = data.frame(
        parameter = c("beta", "gamma", "reporting_rate", "initial_infected", "precip_effect", "precip_lag"),
        start = c(0.30, 1 / 10, 0.15, 100, 0.35, 1),
        lower = c(0.001, 1 / 30, 0.001, 1, -2, 0),
        upper = c(3.000, 1 / 3, 1.000, 10000, 3, 6),
        unit = c("per time step", "per time step", "proportion", "persons", "log multiplier per 1 SD precipitation", "time steps"),
        stringsAsFactors = FALSE
      ),
      notes = "SIR model with precipitation-modified transmission for environmentally mediated leptospirosis risk."
    ),
    measles = list(
      disease = "measles",
      model = "SEIR",
      compartments = c("S", "E", "I", "R"),
      parameters = data.frame(
        parameter = c("beta", "sigma", "gamma", "reporting_rate", "initial_exposed", "initial_infected", "precip_effect"),
        start = c(6.0, 1 / 10, 1 / 7, 0.60, 10, 5, 0),
        lower = c(0.1, 1 / 21, 1 / 14, 0.001, 0, 1, -2),
        upper = c(30.0, 1 / 5, 1 / 3, 1.000, 10000, 10000, 2),
        unit = c("per time step", "per time step", "per time step", "proportion", "persons", "persons", "log multiplier per 1 SD precipitation"),
        stringsAsFactors = FALSE
      ),
      notes = "SEIR model for a highly transmissible immunizing infection. Precipitation is included mainly as a comparison or negative-control environmental covariate."
    )
  )

  defaults[[disease]]
}
