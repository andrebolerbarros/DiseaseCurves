# =============================================================================
# 02_model_functions.R
# Mathematical model definitions for sepsis disease curves
#
# Models are defined as ODE systems for use with deSolve and Stan.
# =============================================================================

library(deSolve)

# =============================================================================
# MODEL 1: Phenomenological (Non-ODE, for curve fitting)
# =============================================================================

#' Double-exponential disease curve
#'
#' Models an acute response (rise) followed by resolution or deterioration.
#' y(t) = baseline + A * exp(-alpha * t) - B * exp(-beta * t)
#'
#' @param t Time vector
#' @param baseline Baseline value
#' @param A Amplitude of acute phase
#' @param alpha Decay rate of acute phase
#' @param B Amplitude of resolution/deterioration
#' @param beta Rate of resolution/deterioration
double_exp_curve <- function(t, baseline, A, alpha, B, beta) {
  baseline + A * exp(-alpha * t) - B * exp(-beta * t)
}

#' Sigmoidal deterioration curve (for non-survivors)
#'
#' y(t) = baseline - delta / (1 + exp(-k * (t - t_half)))
#'
#' @param t Time vector
#' @param baseline Baseline value
#' @param delta Total drop
#' @param k Steepness of decline
#' @param t_half Time of half-maximum drop
sigmoid_decline <- function(t, baseline, delta, k, t_half) {
  baseline - delta / (1 + exp(-k * (t - t_half)))
}

# =============================================================================
# MODEL 2: Simple ODE - Vital Parameters Driven by Latent Disease Severity
# =============================================================================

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


# =============================================================================
# MODEL 3: Full Mechanistic Model (Pathogen + Immune + Vitals)
# =============================================================================

#' Full sepsis ODE system with pathogen and immune dynamics
#'
#' State variables:
#'   P - Pathogen load (log10 CFU/g, transformed to linear for dynamics)
#'   I - Immune effector cells (relative units)
#'   T - Body temperature (degrees C)
#'   W - Body weight (% of baseline)
#'   G - Blood glucose (mg/dL)
#'
#' @param t Time
#' @param state Named vector: c(P, I, T, W, G)
#' @param pars Named list of parameters
full_sepsis_ode <- function(t, state, pars) {
  with(as.list(c(state, pars)), {

    # Pathogen dynamics: growth - immune killing
    dP <- r_P * P * (1 - P / K_P) - alpha_P * I * P / (P + h_P)

    # Immune dynamics: basal production + pathogen-driven activation - death
    dI <- s_I + beta_I * P / (P + h_I) - d_I * I

    # Temperature: homeostasis + inflammation (driven by both P and I)
    inflammation <- f_T * P / (P + h_T) + g_T * I / (I + k_T)
    dT <- alpha_T * (T0 - T) + inflammation

    # Weight: pathogen-driven wasting + recovery
    dW <- -gamma_W * P / (P + h_W + 1e-6) + delta_W * (W0 - W) * pmax(0, 1 - P / K_P)

    # Glucose: metabolic demand from pathogen load and immune activation
    demand <- eta_G * (P + phi * I) / (P + phi * I + h_G + 1e-6)
    dG <- -demand + kappa_G * (G0 - G)

    list(c(dP, dI, dT, dW, dG))
  })
}

#' Default parameter values for full ODE
full_ode_pars_survivor <- function() {
  list(
    # Pathogen
    r_P     = 0.3,     # pathogen growth rate
    K_P     = 1e8,     # pathogen carrying capacity
    alpha_P = 0.5,     # immune killing rate
    h_P     = 1e4,     # half-saturation for killing

    # Immune
    s_I     = 0.1,     # basal immune production
    beta_I  = 2.0,     # activation rate
    h_I     = 1e5,     # half-saturation for activation
    d_I     = 0.1,     # immune cell death rate

    # Temperature
    alpha_T = 0.05,
    f_T     = 2.0,     # pathogen-driven fever
    h_T     = 1e5,
    g_T     = 1.5,     # immune-driven fever
    k_T     = 1.0,
    T0      = 37.0,

    # Weight
    gamma_W = 5.0,
    h_W     = 1e5,
    delta_W = 0.02,
    W0      = 100.0,

    # Glucose
    eta_G   = 50.0,
    phi     = 0.5,     # relative contribution of immune cells to glucose demand
    h_G     = 1e5,
    kappa_G = 0.04,
    G0      = 160.0
  )
}

full_ode_pars_nonsurvivor <- function() {
  pars <- full_ode_pars_survivor()
  # Modify for non-survivor phenotype
  pars$alpha_P <- 0.15    # weaker immune killing
  pars$beta_I  <- 1.0     # slower immune activation
  pars$d_I     <- 0.15    # faster immune exhaustion
  pars$gamma_W <- 8.0     # more wasting
  pars$delta_W <- 0.005   # less recovery
  pars$eta_G   <- 80.0    # more glucose demand
  pars$kappa_G <- 0.02    # weaker homeostasis
  pars
}

#' Solve the full ODE model
solve_full_ode <- function(pars, times = seq(0, 168, by = 1),
                           P0 = 1e3, I0 = 0.5) {
  state <- c(P = P0, I = I0, T = pars$T0, W = pars$W0, G = pars$G0)
  out <- ode(y = state, times = times, func = full_sepsis_ode, parms = pars,
             method = "lsoda")
  as.data.frame(out) %>%
    rename(time_hours = time, pathogen = P, immune = I,
           temperature = T, weight = W, glucose = G)
}
