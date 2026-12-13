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
