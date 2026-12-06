# =============================================================================
# 03_plotting_utils.R
# Plotting utilities for sepsis disease curve visualisation
# =============================================================================

library(tidyverse)
library(patchwork)

# --- Colour palette ---
outcome_colours <- c(
  "survivor"     = "#2166AC",  # blue
  "non-survivor" = "#B2182B"   # red
)

outcome_fills <- c(
  "survivor"     = "#92C5DE",
  "non-survivor" = "#F4A582"
)

# --- Theme ---
theme_sepsis <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      panel.grid.minor = element_blank(),
      strip.text       = element_text(face = "bold", size = base_size),
      legend.position  = "bottom",
      plot.title       = element_text(face = "bold", hjust = 0)
    )
}

# =============================================================================
# Individual Trajectory Plots
# =============================================================================

#' Plot individual trajectories for a single vital parameter
#'
#' @param data Data frame with columns: animal_id, outcome, time_hours, value
#' @param ylab Y-axis label
#' @param title Plot title
#' @param show_mean Overlay group mean trajectory
plot_trajectories <- function(data, ylab, title = NULL, show_mean = TRUE) {
  p <- ggplot(data, aes(x = time_hours, y = value, group = animal_id,
                         colour = outcome)) +
    geom_line(alpha = 0.4, linewidth = 0.5) +
    geom_point(alpha = 0.5, size = 1.2) +
    scale_colour_manual(values = outcome_colours) +
    labs(x = "Time (hours post-CLP)", y = ylab, title = title,
         colour = "Outcome") +
    theme_sepsis()

  if (show_mean) {
    mean_data <- data %>%
      group_by(outcome, time_hours) %>%
      summarise(value = mean(value, na.rm = TRUE), .groups = "drop")
    p <- p +
      geom_line(data = mean_data,
                aes(x = time_hours, y = value, group = outcome),
                linewidth = 1.5, alpha = 0.9) +
      geom_point(data = mean_data,
                 aes(x = time_hours, y = value, group = outcome),
                 size = 3, alpha = 0.9)
  }
  p
}

# =============================================================================
# Multi-Parameter Panel
# =============================================================================

#' Plot all three vital parameters in a faceted panel
#'
#' @param vitals_long Long-format data with columns: animal_id, outcome,
#'        time_hours, parameter, value
plot_vitals_panel <- function(vitals_long) {
  mean_data <- vitals_long %>%
    group_by(outcome, time_hours, parameter) %>%
    summarise(
      mean_val = mean(value, na.rm = TRUE),
      se_val   = sd(value, na.rm = TRUE) / sqrt(sum(!is.na(value))),
      .groups  = "drop"
    )

  ggplot() +
    # Individual trajectories
    geom_line(data = vitals_long,
              aes(x = time_hours, y = value, group = animal_id,
                  colour = outcome),
              alpha = 0.2, linewidth = 0.3) +
    # Mean +/- SE ribbon
    geom_ribbon(data = mean_data,
                aes(x = time_hours,
                    ymin = mean_val - se_val,
                    ymax = mean_val + se_val,
                    fill = outcome),
                alpha = 0.3) +
    # Mean line
    geom_line(data = mean_data,
              aes(x = time_hours, y = mean_val, colour = outcome),
              linewidth = 1.2) +
    geom_point(data = mean_data,
               aes(x = time_hours, y = mean_val, colour = outcome),
               size = 2) +
    facet_wrap(~ parameter, scales = "free_y", ncol = 1) +
    scale_colour_manual(values = outcome_colours) +
    scale_fill_manual(values = outcome_fills) +
    labs(x = "Time (hours post-CLP)", y = "Value",
         colour = "Outcome", fill = "Outcome") +
    theme_sepsis()
}

# =============================================================================
# ODE Model Comparison Plot
# =============================================================================

#' Plot ODE model output against data
#'
#' @param model_out Data frame from solve_simple_ode or solve_full_ode
#' @param obs_data Observed data (long format)
#' @param outcome_label "survivor" or "non-survivor"
plot_ode_fit <- function(model_out, obs_data = NULL, outcome_label = "Model") {
  model_long <- model_out %>%
    select(time_hours, temperature, weight, glucose) %>%
    pivot_longer(-time_hours, names_to = "parameter", values_to = "value") %>%
    mutate(parameter = recode(parameter,
      temperature = "Temperature (C)",
      weight      = "Weight (% baseline)",
      glucose     = "Glucose (mg/dL)"
    ))

  p <- ggplot(model_long, aes(x = time_hours, y = value)) +
    geom_line(colour = "#333333", linewidth = 1) +
    facet_wrap(~ parameter, scales = "free_y", ncol = 1) +
    labs(x = "Time (hours)", y = "Value",
         title = paste("ODE Model:", outcome_label)) +
    theme_sepsis()

  if (!is.null(obs_data)) {
    p <- p +
      geom_point(data = obs_data, aes(x = time_hours, y = value),
                 alpha = 0.5, colour = outcome_colours[outcome_label],
                 size = 1.5)
  }
  p
}

# =============================================================================
# Bayesian Posterior Plots
# =============================================================================

#' Plot posterior distributions from Stan fit
#'
#' @param draws Posterior draws (data frame or matrix)
#' @param pars Character vector of parameter names to plot
plot_posteriors <- function(draws, pars) {
  draws_long <- draws %>%
    select(all_of(pars)) %>%
    pivot_longer(everything(), names_to = "parameter", values_to = "value")

  ggplot(draws_long, aes(x = value)) +
    geom_histogram(aes(y = after_stat(density)),
                   bins = 50, fill = "#92C5DE", colour = "white") +
    geom_density(linewidth = 0.8, colour = "#2166AC") +
    facet_wrap(~ parameter, scales = "free") +
    labs(x = "Value", y = "Density", title = "Posterior Distributions") +
    theme_sepsis()
}

#' Posterior predictive check: overlay model predictions on data
#'
#' @param pp_draws Matrix of posterior predictive draws (rows = draws, cols = obs)
#' @param obs_data Observed data vector
#' @param time Time vector matching columns of pp_draws
plot_ppc <- function(pp_draws, obs_data, time, n_draws = 50) {
  # Sample a subset of draws
  idx <- sample(nrow(pp_draws), min(n_draws, nrow(pp_draws)))

  pp_df <- as.data.frame(t(pp_draws[idx, ])) %>%
    mutate(time = time) %>%
    pivot_longer(-time, names_to = "draw", values_to = "value")

  obs_df <- tibble(time = time, value = obs_data)

  ggplot() +
    geom_line(data = pp_df, aes(x = time, y = value, group = draw),
              alpha = 0.1, colour = "#2166AC") +
    geom_point(data = obs_df, aes(x = time, y = value),
               colour = "black", size = 2) +
    geom_line(data = obs_df, aes(x = time, y = value),
              colour = "black", linewidth = 1) +
    labs(x = "Time (hours)", y = "Value",
         title = "Posterior Predictive Check") +
    theme_sepsis()
}
