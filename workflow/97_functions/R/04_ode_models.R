# Functions only: no top-level code that does work. Packages are attached by the caller.

#' Simple sepsis ODE system
#'
#' State variables:
#'   S - Disease severity (latent, unitless, 0-1 scale)
#'   T - Body temperature (degrees C)
#'   W - Body weight (% of baseline)
#'   G - Blood glucose (mg/dL)
#'
#' @param t Time
#' @param state Named vector: c(S, T, W, G)
#' @param pars Named list of parameters
simple_sepsis_ode <- function(t, state, pars) {
  with(as.list(c(state, pars)), {

    # Disease severity dynamics (logistic growth with immune clearance)
    dS <- r_S * S * (1 - S / K_S) - c_S * S

    # Temperature: homeostatic regulation + inflammatory drive
    dT <- alpha_T * (T0 - T) + beta_T * S

    # Weight: disease-driven loss + recovery (only when severity decreasing)
    recovery <- delta_W * pmax(0, W0 - W) * pmax(0, 1 - S)
    dW <- -gamma_W * S + recovery

    # Glucose: metabolic demand from disease + homeostasis
    dG <- -eta_G * S + kappa_G * (G0 - G)

    list(c(dS, dT, dW, dG))
  })
}

#' Default parameter values for simple ODE
simple_ode_pars_survivor <- function() {
  list(
    r_S     = 0.15,   # severity growth rate
    K_S     = 0.6,    # severity carrying capacity (moderate for survivors)
    c_S     = 0.12,   # immune clearance rate (higher = better clearance)
    alpha_T = 0.05,   # temperature regulation rate
    beta_T  = 3.0,    # inflammatory fever drive
    T0      = 37.0,   # baseline temperature
    gamma_W = 8.0,    # weight loss rate from disease
    delta_W = 0.03,   # weight recovery rate
    W0      = 100.0,  # baseline weight (%)
    eta_G   = 40.0,   # glucose consumption by disease
    kappa_G = 0.04,   # glucose homeostasis rate
    G0      = 160.0   # baseline glucose
  )
}

simple_ode_pars_nonsurvivor <- function() {
  list(
    r_S     = 0.20,   # faster severity growth
    K_S     = 1.0,    # higher ceiling
    c_S     = 0.05,   # impaired clearance
    alpha_T = 0.05,
    beta_T  = 3.0,
    T0      = 37.0,
    gamma_W = 12.0,   # more weight loss
    delta_W = 0.01,   # less recovery
    W0      = 100.0,
    eta_G   = 60.0,   # more glucose consumption
    kappa_G = 0.03,   # weaker homeostasis
    G0      = 160.0
  )
}

#' Solve the simple ODE model
#'
#' @param pars Parameter list
#' @param times Time vector (hours)
#' @param S0 Initial disease severity
#' @return data.frame with columns: time, S, T, W, G
solve_simple_ode <- function(pars, times = seq(0, 168, by = 1), S0 = 0.01) {
  state <- c(S = S0, T = pars$T0, W = pars$W0, G = pars$G0)
  out <- ode(y = state, times = times, func = simple_sepsis_ode, parms = pars,
             method = "lsoda")
  as.data.frame(out) %>%
    rename(time_hours = time, severity = S, temperature = T,
           weight = W, glucose = G)
}

#' Plot ODE model output against data
#'
#' @param model_out Data frame from solve_simple_ode or solve_full_ode
#' @param obs_data Observed data (long format)
#' @param outcome_label "survivor" or "non-survivor"
plot_ode_fit <- function(model_out, obs_data = NULL, outcome_label = "Model",
                         colours, line_colour) {
  model_long <- model_out %>%
    select(time_hours, temperature, weight, glucose) %>%
    pivot_longer(-time_hours, names_to = "parameter", values_to = "value") %>%
    mutate(parameter = recode(parameter,
      temperature = "Temperature (C)",
      weight      = "Weight (% baseline)",
      glucose     = "Glucose (mg/dL)"
    ))

  p <- ggplot(model_long, aes(x = time_hours, y = value)) +
    geom_line(colour = line_colour, linewidth = 1) +
    facet_wrap(~ parameter, scales = "free_y", ncol = 1) +
    labs(x = "Time (hours)", y = "Value",
         title = paste("ODE Model:", outcome_label)) +
    theme_sepsis()

  if (!is.null(obs_data)) {
    p <- p +
      geom_point(data = obs_data, aes(x = time_hours, y = value),
                 alpha = 0.5, colour = colours[outcome_label],
                 size = 1.5)
  }
  p
}
