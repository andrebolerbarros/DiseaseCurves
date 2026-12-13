# Functions only: no top-level code that does work. Packages are attached by the caller.
# full_sepsis_ode must match full_sepsis.stan (decision D10).

#' Full sepsis ODE system with pathogen and immune dynamics
#'
#' Vitals relax towards targets that depend on the pathogen load (`D15`):
#' temperature T0 + f_T x1 - H_T x2, weight W0 - L_W x1, glucose G0 - L_G x1.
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
    P <- max(P, 1e-10)
    I <- max(I, 1e-10)

    # Two saturating signals of the pathogen load: x1 is half way at h_P (fever, weight, glucose),
    # x2 at rho * h_P (hypothermia, only at very high load)
    x1 <- P / (P + h_P)
    x2 <- P / (P + rho * h_P)

    # Pathogen dynamics: growth - killing by immune cells (per cell, D15)
    dP <- r_P * P * (1 - P / K_P) - alpha_P * I * P

    # Immune dynamics: basal production + pathogen-driven activation - death
    dI <- s_I + beta_I * P / (P + h_I) - d_I * I

    # Vitals move to targets set by the pathogen, so they stay bounded (D15)
    dT <- alpha_T * (T0 + f_T * x1 - H_T * x2 - T)
    dW <- k_W * (W0 - L_W * x1 - W)
    dG <- k_G * (G0 - L_G * x1 - G)

    list(c(dP, dI, dT, dW, dG))
  })
}

# Default parameters of one outcome group ("survivor" or "non-survivor").
full_ode_pars <- function(p, group) {
  if (is.null(p$parameters[[group]])) stop("No parameters for group: ", group, call. = FALSE)
  p$parameters[[group]]
}

#' Solve the full ODE model
solve_full_ode <- function(pars, times, P0, I0) {
  state <- c(P = P0, I = I0, T = pars$T0, W = pars$W0, G = pars$G0)
  out <- ode(y = state, times = times, func = full_sepsis_ode, parms = pars,
             method = "lsoda")
  as.data.frame(out) %>%
    rename(time_hours = time, pathogen = P, immune = I,
           temperature = T, weight = W, glucose = G)
}

plot_full_forward_sim <- function(sim, colours) {
  panel <- function(column, ylab, xlab = waiver(), title = waiver()) {
    ggplot(sim, aes(x = time_hours, y = .data[[column]], colour = outcome)) +
      geom_line(linewidth = 1.2) +
      scale_colour_manual(values = colours) +
      labs(x = xlab, y = ylab, title = title) +
      theme_sepsis()
  }
  (panel("pathogen_log10", "Log10 Pathogen", title = "Pathogen Dynamics") /
     panel("immune", "Immune Cells (rel.)", title = "Immune Response") /
     panel("temperature", "Temperature (C)") /
     panel("weight", "Weight (%)") /
     panel("glucose", "Glucose (mg/dL)", xlab = "Time (hours)")) +
    plot_annotation(title = "Full Mechanistic Model: Forward Simulation")
}

plot_phase_portraits <- function(sim, colours) {
  portrait <- function(column, ylab, title) {
    ggplot(sim, aes(x = pathogen_log10, y = .data[[column]], colour = outcome)) +
      geom_path(linewidth = 1, arrow = arrow(length = unit(0.2, "cm"), type = "closed")) +
      scale_colour_manual(values = colours) +
      labs(x = "Log10 Pathogen", y = ylab, title = title) +
      theme_sepsis()
  }
  portrait("immune", "Immune Cells", "Pathogen-Immune Phase Portrait") |
    portrait("temperature", "Temperature (C)", "Pathogen-Temperature Phase Portrait")
}

# Terminal pathogen and immune observations in the order of `animals`; 0 and has_* = 0 when absent.
terminal_observations <- function(terminal, animals, p) {
  matched <- terminal %>%
    mutate(mean_cfu_log10 = rowMeans(pick(starts_with(p$cfu_prefix)), na.rm = TRUE))
  n <- length(animals)
  out <- list(obs_pathogen_log10 = rep(0, n), has_pathogen = rep(0L, n),
              obs_immune = rep(0, n), has_immune = rep(0L, n), sacrifice_time = rep(0, n))
  for (i in seq_len(n)) {
    row <- matched %>% filter(animal_id == animals[i])
    if (nrow(row) == 1) {
      out$obs_pathogen_log10[i] <- row$mean_cfu_log10
      out$has_pathogen[i] <- 1L
      out$obs_immune[i] <- row[[p$immune_column]] / p$immune_divisor
      out$has_immune[i] <- 1L
      if (is.na(row[[p$time_column]])) stop("No sacrifice time for ", animals[i], call. = FALSE)
      out$sacrifice_time[i] <- row[[p$time_column]]
    }
  }
  out
}

# Data list of full_sepsis.stan.
# `rho` is the fixed ratio of the hypothermia to the fever half-saturation (s6 parameters).
build_stan_data_full <- function(vitals, terminal, p, rho) {
  if (!is.numeric(rho) || length(rho) != 1 || rho <= 0) stop("rho must be one positive number", call. = FALSE)
  m <- build_obs_matrices(vitals)
  group_vec <- vitals %>%
    distinct(animal_id, outcome) %>%
    arrange(animal_id) %>%
    mutate(g = as.integer(outcome)) %>%
    pull(g)
  term <- terminal_observations(terminal, m$animals, p)
  c(list(N_animals = length(m$animals), N_time = length(m$time_points), N_groups = 2L, group = group_vec,
         times = m$time_points, rho = rho, obs_temp = m$obs_temp, obs_weight = m$obs_weight,
         obs_glucose = m$obs_glucose, obs_mask_temp = m$obs_mask_temp,
         obs_mask_weight = m$obs_mask_weight, obs_mask_glucose = m$obs_mask_glucose),
    term,
    list(baseline_temp = m$obs_temp[, 1], baseline_weight = m$obs_weight[, 1],
         baseline_glucose = m$obs_glucose[, 1]))
}

# Placeholder (Q10): returns NA probabilities.
#' Predict outcome probability for a new animal given partial trajectory
#'
#' @param partial_data Data frame with time_hours and observed values
#' @param fit Stan fit object
#' @param stan_data Stan data list (for baselines)
#' @param prior_survival Prior probability of survival (default 0.5)
predict_outcome <- function(partial_data, fit, stan_data, prior_survival = 0.5) {
  draws <- as_draws_df(fit$draws())
  n_draws <- nrow(draws)

  # This is a placeholder for the full implementation
  # In practice, you would:
  # 1. Extract parameter draws for each group
  # 2. For each draw, solve ODE and compute likelihood of partial_data
  # 3. Average likelihoods and apply Bayes' rule

  cat("Prediction function defined. Requires Stan fit with posterior draws.\n")
  cat("Full implementation depends on the specific data structure.\n")

  return(list(
    p_survivor     = NA,
    p_nonsurvivor  = NA,
    prediction     = NA,
    n_draws_used   = n_draws
  ))
}
