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

# Animal x time matrices of the vitals. A cell is observed (mask 1) when the temperature is present.
# fill_na = TRUE also replaces a missing weight or glucose in an observed cell by 0 (Q13).
build_obs_matrices <- function(vitals, fill_na = TRUE) {
  animals <- sort(unique(vitals$animal_id))
  time_points <- sort(unique(vitals$time_hours))
  empty <- matrix(0, length(animals), length(time_points))
  obs_temp <- obs_weight <- obs_glucose <- empty
  obs_mask <- matrix(0L, length(animals), length(time_points))

  for (i in seq_along(animals)) {
    animal_data <- vitals %>% filter(animal_id == animals[i]) %>% arrange(time_hours)
    for (j in seq_along(time_points)) {
      row <- animal_data %>% filter(time_hours == time_points[j])
      if (nrow(row) == 1 && !is.na(row$temperature_C)) {
        obs_temp[i, j]    <- row$temperature_C
        obs_weight[i, j]  <- row$weight_pct
        obs_glucose[i, j] <- row$glucose_mgdl
        obs_mask[i, j]    <- 1L
      }
    }
  }
  if (fill_na) {
    obs_weight[is.na(obs_weight)]   <- 0
    obs_glucose[is.na(obs_glucose)] <- 0
  }
  list(animals = animals, time_points = time_points, obs_temp = obs_temp,
       obs_weight = obs_weight, obs_glucose = obs_glucose, obs_mask = obs_mask)
}

# Data list of ode_sepsis.stan. Groups: 1 = survivor, 2 = non-survivor; baselines are the first time point.
build_stan_data_simple <- function(vitals) {
  m <- build_obs_matrices(vitals)
  group_lookup <- vitals %>% distinct(animal_id, outcome) %>% mutate(group = as.integer(outcome))
  list(
    N_animals   = length(m$animals),
    N_time      = length(m$time_points),
    N_groups    = 2L,
    group       = group_lookup$group[match(m$animals, group_lookup$animal_id)],
    times       = m$time_points,
    obs_temp    = m$obs_temp,
    obs_weight  = m$obs_weight,
    obs_glucose = m$obs_glucose,
    obs_mask    = m$obs_mask,
    baseline_temp    = m$obs_temp[, 1],
    baseline_weight  = m$obs_weight[, 1],
    baseline_glucose = m$obs_glucose[, 1]
  )
}

# Columns of one animal in the draws of an array[N_animals, N_time] quantity.
# The columns are column-major: the animal index varies fastest.
rep_columns <- function(rep_matrix, idx, n_animals, n_time) {
  rep_matrix[, seq(idx, by = n_animals, length.out = n_time), drop = FALSE]
}

# Natural-scale draws of the three group parameters, in long format.
posterior_group_comparison <- function(draws_df) {
  draws_df %>%
    transmute(
      `r_S (survivor)`     = exp(`log_r_S[1]`),
      `r_S (non-survivor)` = exp(`log_r_S[2]`),
      `K_S (survivor)`     = exp(`log_K_S[1]`),
      `K_S (non-survivor)` = exp(`log_K_S[2]`),
      `c_S (survivor)`     = exp(`log_c_S[1]`),
      `c_S (non-survivor)` = exp(`log_c_S[2]`)
    ) %>%
    pivot_longer(everything(), names_to = "parameter", values_to = "value") %>%
    separate(parameter, into = c("param", "group"), sep = " \\(") %>%
    mutate(group = str_remove(group, "\\)"))
}

plot_group_posteriors <- function(comparison, fills) {
  ggplot(comparison, aes(x = value, fill = group)) +
    geom_density(alpha = 0.5) +
    facet_wrap(~ param, scales = "free") +
    scale_fill_manual(values = fills) +
    labs(x = "Parameter Value", fill = "Outcome",
         title = "Posterior Distributions: Survivor vs Non-Survivor") +
    theme_sepsis()
}

# Number of observations in the good, ok and bad Pareto-k ranges.
pareto_k_counts <- function(k, cutoffs) {
  c(good = sum(k < cutoffs[1]),
    ok   = sum(k >= cutoffs[1] & k < cutoffs[2]),
    bad  = sum(k >= cutoffs[2]))
}
