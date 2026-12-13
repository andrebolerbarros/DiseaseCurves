# Functions only: no top-level code that does work. Packages are attached by the caller.

#' Plot individual trajectories for a single vital parameter
#'
#' @param data Data frame with columns: animal_id, outcome, time_hours, value
#' @param ylab Y-axis label
#' @param title Plot title
#' @param show_mean Overlay group mean trajectory
plot_trajectories <- function(data, ylab, title = NULL, show_mean = TRUE, colours) {
  p <- ggplot(data, aes(x = time_hours, y = value, group = animal_id,
                         colour = outcome)) +
    geom_line(alpha = 0.4, linewidth = 0.5) +
    geom_point(alpha = 0.5, size = 1.2) +
    scale_colour_manual(values = colours) +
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

#' Plot all three vital parameters in a faceted panel
#'
#' @param vitals_long Long-format data with columns: animal_id, outcome,
#'        time_hours, parameter, value
plot_vitals_panel <- function(vitals_long, colours, fills) {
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
    scale_colour_manual(values = colours) +
    scale_fill_manual(values = fills) +
    labs(x = "Time (hours post-CLP)", y = "Value",
         colour = "Outcome", fill = "Outcome") +
    theme_sepsis()
}

# Mean and SD of each vital per outcome group and time point.
summarise_by_group_time <- function(vitals) {
  vitals %>%
    group_by(outcome, time_hours) %>%
    summarise(
      n = sum(!is.na(temperature_C)),
      temp_mean  = round(mean(temperature_C, na.rm = TRUE), 1),
      temp_sd    = round(sd(temperature_C, na.rm = TRUE), 1),
      wt_mean    = round(mean(weight_pct, na.rm = TRUE), 1),
      wt_sd      = round(sd(weight_pct, na.rm = TRUE), 1),
      gluc_mean  = round(mean(glucose_mgdl, na.rm = TRUE), 0),
      gluc_sd    = round(sd(glucose_mgdl, na.rm = TRUE), 0),
      .groups = "drop"
    )
}

rates_long <- function(vitals) {
  vitals %>%
    select(animal_id, outcome, time_hours, temp_rate, weight_rate, glucose_rate) %>%
    pivot_longer(cols = ends_with("_rate"), names_to = "parameter", values_to = "rate") %>%
    mutate(parameter = recode(parameter,
      temp_rate    = "dTemp/dt (C/h)",
      weight_rate  = "dWeight/dt (%/h)",
      glucose_rate = "dGlucose/dt (mg/dL/h)"
    )) %>%
    filter(!is.na(rate))
}

plot_rates <- function(rates, smoother, colours) {
  ggplot(rates, aes(x = time_hours, y = rate, colour = outcome)) +
    geom_hline(yintercept = 0, linetype = "dashed", colour = "grey50") +
    geom_point(alpha = 0.4) +
    geom_smooth(method = smoother, se = TRUE, alpha = 0.2) +
    facet_wrap(~ parameter, scales = "free_y", ncol = 1) +
    scale_colour_manual(values = colours) +
    labs(x = "Time (hours)", y = "Rate of change", colour = "Outcome",
         title = "Rates of Change Over Time") +
    theme_sepsis()
}

plot_temp_glucose <- function(vitals, smoother, colours) {
  vitals %>%
    filter(!is.na(temperature_C) & !is.na(weight_pct) & !is.na(glucose_mgdl)) %>%
    ggplot(aes(x = temperature_C, y = glucose_mgdl, colour = outcome)) +
    geom_point(alpha = 0.5) +
    geom_smooth(method = smoother, se = FALSE) +
    facet_wrap(~ time_hours, labeller = labeller(time_hours = function(x) paste(x, "h"))) +
    scale_colour_manual(values = colours) +
    labs(x = "Temperature (C)", y = "Glucose (mg/dL)",
         title = "Temperature-Glucose Relationship Over Time") +
    theme_sepsis()
}

terminal_long_cfu <- function(terminal) {
  terminal %>%
    select(animal_id, outcome, starts_with("cfu_")) %>%
    pivot_longer(starts_with("cfu_"), names_to = "organ", values_to = "log10_cfu") %>%
    mutate(organ = str_replace(organ, "cfu_", "") %>% str_replace("_log10", ""))
}

terminal_long_immune <- function(terminal) {
  terminal %>%
    select(animal_id, outcome, ends_with("_pct")) %>%
    pivot_longer(ends_with("_pct"), names_to = "cell_type", values_to = "percent") %>%
    mutate(cell_type = str_replace(cell_type, "_pct", ""))
}

# Boxplots of pathogen load and immune cells at sacrifice.
plot_terminal <- function(terminal, outcome_levels, fills) {
  terminal <- terminal %>% mutate(outcome = factor(outcome, levels = outcome_levels))
  p_cfu <- ggplot(terminal_long_cfu(terminal), aes(x = organ, y = log10_cfu, fill = outcome)) +
    geom_boxplot(alpha = 0.7, outlier.alpha = 0.5) +
    scale_fill_manual(values = fills) +
    labs(x = "Organ", y = "Log10 CFU/g", fill = "Outcome", title = "Pathogen Load at Sacrifice") +
    theme_sepsis()
  p_immune <- ggplot(terminal_long_immune(terminal), aes(x = cell_type, y = percent, fill = outcome)) +
    geom_boxplot(alpha = 0.7, outlier.alpha = 0.5) +
    scale_fill_manual(values = fills) +
    labs(x = "Cell Type", y = "% of Live Cells", fill = "Outcome", title = "Immune Cell Composition at Sacrifice") +
    theme_sepsis()
  p_cfu / p_immune
}
