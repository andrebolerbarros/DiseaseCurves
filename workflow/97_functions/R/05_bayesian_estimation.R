# Functions only: no top-level code that does work. Packages are attached by the caller.

#' Plot posterior distributions from Stan fit
#'
#' @param draws Posterior draws (data frame or matrix)
#' @param pars Character vector of parameter names to plot
plot_posteriors <- function(draws, pars, colour, fill) {
  draws_long <- draws %>%
    select(all_of(pars)) %>%
    pivot_longer(everything(), names_to = "parameter", values_to = "value")

  ggplot(draws_long, aes(x = value)) +
    geom_histogram(aes(y = after_stat(density)),
                   bins = 50, fill = fill, colour = "white") +
    geom_density(linewidth = 0.8, colour = colour) +
    facet_wrap(~ parameter, scales = "free") +
    labs(x = "Value", y = "Density", title = "Posterior Distributions") +
    theme_sepsis()
}

#' Posterior predictive check: overlay model predictions on data
#'
#' @param pp_draws Matrix of posterior predictive draws (rows = draws, cols = obs)
#' @param obs_data Observed data vector
#' @param time Time vector matching columns of pp_draws
plot_ppc <- function(pp_draws, obs_data, time, n_draws = 50, colour) {
  # Sample a subset of draws
  idx <- sample(nrow(pp_draws), min(n_draws, nrow(pp_draws)))

  pp_df <- as.data.frame(t(pp_draws[idx, ])) %>%
    mutate(time = time) %>%
    pivot_longer(-time, names_to = "draw", values_to = "value")

  obs_df <- tibble(time = time, value = obs_data)

  ggplot() +
    geom_line(data = pp_df, aes(x = time, y = value, group = draw),
              alpha = 0.1, colour = colour) +
    geom_point(data = obs_df, aes(x = time, y = value),
               colour = "black", size = 2) +
    geom_line(data = obs_df, aes(x = time, y = value),
              colour = "black", linewidth = 1) +
    labs(x = "Time (hours)", y = "Value",
         title = "Posterior Predictive Check") +
    theme_sepsis()
}
