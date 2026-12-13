# Functions only: no top-level code that does work. Packages are attached by the caller.

#' Simple sepsis ODE system
#'
#' Every vital moves towards a target that depends on S, so it stays bounded
#' (`D15`): temperature T0 + a_T S - b_T S^2, weight W0 - L_W S, glucose G0 - L_G S.
#' The clearance term c_S t/(t + t_c) ramps up with time (adaptive response).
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

    # Disease severity: logistic growth, clearance that ramps up over time
    dS <- r_S * S * (1 - S / K_S) - c_S * t / (t + t_c) * S

    # Temperature: moves to a target that rises (fever) then falls (hypothermia) with S
    dT <- alpha_T * (T0 + a_T * S - b_T * S^2 - T)

    # Weight and glucose: move to targets that fall with S
    dW <- k_W * (W0 - L_W * S - W)
    dG <- k_G * (G0 - L_G * S - G)

    list(c(dS, dT, dW, dG))
  })
}

# Default parameters of one outcome group ("survivor" or "non-survivor").
simple_ode_pars <- function(p, group) {
  if (is.null(p$parameters[[group]])) stop("No parameters for group: ", group, call. = FALSE)
  p$parameters[[group]]
}

#' Solve the simple ODE model
#'
#' @param pars Parameter list
#' @param times Time vector (hours)
#' @param S0 Initial disease severity
#' @return data.frame with columns: time, S, T, W, G
solve_simple_ode <- function(pars, times, S0) {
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

# Changes one parameter at a time around `base_pars` and solves the model for each multiplier.
run_sensitivity <- function(base_pars, times, p) {
  results <- list()
  for (param in p$sensitivity$parameters) {
    base_val <- base_pars[[param]]
    for (mult in p$sensitivity$multipliers) {
      pars_mod <- base_pars
      pars_mod[[param]] <- base_val * mult
      sol <- tryCatch(solve_simple_ode(pars_mod, times, p$S0), error = function(e) NULL)
      if (!is.null(sol)) {
        results[[length(results) + 1]] <- sol %>% mutate(parameter = param, multiplier = mult)
      }
    }
  }
  bind_rows(results) %>% mutate(multiplier = factor(multiplier))
}

plot_sensitivity <- function(sens) {
  ggplot(sens, aes(x = time_hours, y = temperature, colour = multiplier, group = multiplier)) +
    geom_line(linewidth = 0.8) +
    facet_wrap(~ parameter, scales = "free_y") +
    scale_colour_viridis_d(option = "C") +
    labs(x = "Time (h)", y = "Temperature (C)", colour = "Multiplier",
         title = "Parameter Sensitivity: Effect on Temperature") +
    theme_sepsis()
}

vital_group_means <- function(vitals) {
  vitals %>%
    group_by(outcome, time_hours) %>%
    summarise(
      temp_mean = mean(temperature_C, na.rm = TRUE),
      wt_mean   = mean(weight_pct, na.rm = TRUE),
      gluc_mean = mean(glucose_mgdl, na.rm = TRUE),
      .groups = "drop"
    )
}

# Sum of squared scaled residuals. `par_vec` holds log parameters in the order of p$optim$parameters.
# The other parameters are the defaults of `group`.
ode_residuals <- function(par_vec, data_group, time_obs, p, group) {
  pars <- simple_ode_pars(p, group)
  pars[unlist(p$optim$parameters)] <- as.list(exp(par_vec))

  sol <- tryCatch(solve_simple_ode(pars, time_obs, p$S0), error = function(e) NULL)
  if (is.null(sol)) return(p$optim$failure_penalty)

  scales <- p$residual_scales
  r_temp <- (data_group$temp_mean - sol$temperature) / scales$temperature
  r_wt   <- (data_group$wt_mean - sol$weight) / scales$weight
  r_gluc <- (data_group$gluc_mean - sol$glucose) / scales$glucose

  sum(r_temp^2 + r_wt^2 + r_gluc^2, na.rm = TRUE)
}

# Least-squares fit for one group, starting from that group's default values.
fit_ode_ls <- function(data_group, time_obs, group, p) {
  init <- log(unlist(simple_ode_pars(p, group)[unlist(p$optim$parameters)], use.names = FALSE))
  opt <- optim(par = init, fn = ode_residuals, data_group = data_group, time_obs = time_obs, p = p, group = group,
               method = p$optim$method, control = list(maxit = p$optim$maxit))
  list(par = exp(opt$par), value = opt$value, convergence = opt$convergence)
}

plot_forward_sim <- function(sim_data, colours) {
  panel <- function(column, ylab, title = NULL) {
    ggplot(sim_data, aes(x = time_hours, y = .data[[column]], colour = outcome)) +
      geom_line(linewidth = 1.2) +
      scale_colour_manual(values = colours) +
      labs(x = "Time (h)", y = ylab, title = title) +
      theme_sepsis()
  }
  (panel("severity", "Disease Severity S(t)", "Latent Severity") /
     panel("temperature", "Temperature (C)") /
     panel("weight", "Weight (% baseline)") /
     panel("glucose", "Glucose (mg/dL)")) +
    plot_annotation(title = "Simple ODE Model: Forward Simulation",
                    subtitle = "Default parameters for survivor (blue) vs non-survivor (red)")
}

plot_ode_overlay <- function(group_means, sim_data, colours) {
  panel <- function(mean_column, sim_column, ylab, title) {
    ggplot() +
      geom_point(data = group_means, aes(x = time_hours, y = .data[[mean_column]], colour = outcome), size = 3) +
      geom_line(data = sim_data, aes(x = time_hours, y = .data[[sim_column]], colour = outcome),
                linewidth = 1, linetype = "dashed") +
      scale_colour_manual(values = colours) +
      labs(x = "Time (h)", y = ylab, title = title) +
      theme_sepsis()
  }
  (panel("temp_mean", "temperature", "Temperature (C)", "Temperature: Data vs ODE") /
     panel("wt_mean", "weight", "Weight (% baseline)", "Weight: Data vs ODE") /
     panel("gluc_mean", "glucose", "Glucose (mg/dL)", "Glucose: Data vs ODE")) +
    plot_annotation(title = "ODE Forward Simulation vs Observed Group Means",
                    subtitle = "Dashed = model, points = data")
}
