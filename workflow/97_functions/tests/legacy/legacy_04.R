# Verbatim chunks of notebook 04 (tag pre-migration). Deleted in migration step 11.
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


times <- seq(0, 168, by = 0.5)

# Solve for both phenotypes
sol_surv    <- solve_simple_ode(simple_ode_pars_survivor(), times)
sol_nonsurv <- solve_simple_ode(simple_ode_pars_nonsurvivor(), times)

# Combine
sim_data <- bind_rows(
  sol_surv %>% mutate(outcome = "survivor"),
  sol_nonsurv %>% mutate(outcome = "non-survivor")
) %>%
  mutate(outcome = factor(outcome, levels = c("survivor", "non-survivor")))

# Plot severity
p_sev <- ggplot(sim_data, aes(x = time_hours, y = severity, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Disease Severity S(t)", title = "Latent Severity") +
  theme_sepsis()

# Plot vital parameters
p_temp <- ggplot(sim_data, aes(x = time_hours, y = temperature, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Temperature (C)") +
  theme_sepsis()

p_wt <- ggplot(sim_data, aes(x = time_hours, y = weight, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Weight (% baseline)") +
  theme_sepsis()

p_gluc <- ggplot(sim_data, aes(x = time_hours, y = glucose, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Glucose (mg/dL)") +
  theme_sepsis()

(p_sev / p_temp / p_wt / p_gluc) +
  plot_annotation(
    title = "Simple ODE Model: Forward Simulation",
    subtitle = "Default parameters for survivor (blue) vs non-survivor (red)"
  )
# Vary key parameters one at a time around the survivor baseline
base_pars <- simple_ode_pars_survivor()
sensitivity_params <- c("r_S", "K_S", "c_S", "beta_T", "gamma_W", "eta_G")

sens_results <- list()
for (param in sensitivity_params) {
  base_val <- base_pars[[param]]
  multipliers <- c(0.5, 0.75, 1.0, 1.5, 2.0)

  for (mult in multipliers) {
    pars_mod <- base_pars
    pars_mod[[param]] <- base_val * mult

    sol <- tryCatch(
      solve_simple_ode(pars_mod, times),
      error = function(e) NULL
    )

    if (!is.null(sol)) {
      sens_results[[length(sens_results) + 1]] <- sol %>%
        mutate(parameter = param, multiplier = mult)
    }
  }
}

sens_df <- bind_rows(sens_results) %>%
  mutate(multiplier = factor(multiplier))

# Plot temperature sensitivity
ggplot(sens_df, aes(x = time_hours, y = temperature,
                     colour = multiplier, group = multiplier)) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~ parameter, scales = "free_y") +
  scale_colour_viridis_d(option = "C") +
  labs(x = "Time (h)", y = "Temperature (C)",
       colour = "Multiplier",
       title = "Parameter Sensitivity: Effect on Temperature") +
  theme_sepsis()
# Compute group means from data
group_means <- vitals %>%
  group_by(outcome, time_hours) %>%
  summarise(
    temp_mean = mean(temperature_C, na.rm = TRUE),
    wt_mean   = mean(weight_pct, na.rm = TRUE),
    gluc_mean = mean(glucose_mgdl, na.rm = TRUE),
    .groups = "drop"
  )

# Overlay
p1 <- ggplot() +
  geom_point(data = group_means, aes(x = time_hours, y = temp_mean, colour = outcome),
             size = 3) +
  geom_line(data = sim_data, aes(x = time_hours, y = temperature, colour = outcome),
            linewidth = 1, linetype = "dashed") +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Temperature (C)",
       title = "Temperature: Data vs ODE") +
  theme_sepsis()

p2 <- ggplot() +
  geom_point(data = group_means, aes(x = time_hours, y = wt_mean, colour = outcome),
             size = 3) +
  geom_line(data = sim_data, aes(x = time_hours, y = weight, colour = outcome),
            linewidth = 1, linetype = "dashed") +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Weight (% baseline)",
       title = "Weight: Data vs ODE") +
  theme_sepsis()

p3 <- ggplot() +
  geom_point(data = group_means, aes(x = time_hours, y = gluc_mean, colour = outcome),
             size = 3) +
  geom_line(data = sim_data, aes(x = time_hours, y = glucose, colour = outcome),
            linewidth = 1, linetype = "dashed") +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Glucose (mg/dL)",
       title = "Glucose: Data vs ODE") +
  theme_sepsis()

(p1 / p2 / p3) +
  plot_annotation(
    title = "ODE Forward Simulation vs Observed Group Means",
    subtitle = "Dashed = model, points = data"
  )
# Objective function: sum of squared residuals across all three parameters
ode_residuals <- function(par_vec, data_group, time_obs) {
  pars <- simple_ode_pars_survivor()  # template

  # Map optimisation vector to parameters
  pars$r_S     <- exp(par_vec[1])
  pars$K_S     <- exp(par_vec[2])
  pars$c_S     <- exp(par_vec[3])
  pars$beta_T  <- exp(par_vec[4])
  pars$gamma_W <- exp(par_vec[5])
  pars$eta_G   <- exp(par_vec[6])

  sol <- tryCatch(
    solve_simple_ode(pars, time_obs),
    error = function(e) NULL
  )

  if (is.null(sol)) return(1e10)

  # Compute residuals (normalised by scale)
  r_temp <- (data_group$temp_mean - sol$temperature) / 2

  r_wt   <- (data_group$wt_mean - sol$weight) / 5
  r_gluc <- (data_group$gluc_mean - sol$glucose) / 20

  sum(r_temp^2 + r_wt^2 + r_gluc^2, na.rm = TRUE)
}

# Fit for each group
time_obs <- sort(unique(group_means$time_hours))

opt_results <- list()
for (out in c("survivor", "non-survivor")) {
  dat <- group_means %>% filter(outcome == out, time_hours %in% time_obs)

  init <- if (out == "survivor") {
    log(c(0.15, 0.6, 0.12, 3.0, 8.0, 40.0))
  } else {
    log(c(0.20, 1.0, 0.05, 3.0, 12.0, 60.0))
  }

  opt <- optim(
    par = init,
    fn = ode_residuals,
    data_group = dat,
    time_obs = time_obs,
    method = "Nelder-Mead",
    control = list(maxit = 5000)
  )

  opt_results[[out]] <- list(
    par = exp(opt$par),
    value = opt$value,
    convergence = opt$convergence
  )

  cat(out, "- Converged:", opt$convergence == 0,
      "  Objective:", round(opt$value, 2), "\n")
  cat("  r_S =", round(exp(opt$par[1]), 4),
      " K_S =", round(exp(opt$par[2]), 3),
      " c_S =", round(exp(opt$par[3]), 4),
      " beta_T =", round(exp(opt$par[4]), 2),
      " gamma_W =", round(exp(opt$par[5]), 2),
      " eta_G =", round(exp(opt$par[6]), 2), "\n\n")
}
