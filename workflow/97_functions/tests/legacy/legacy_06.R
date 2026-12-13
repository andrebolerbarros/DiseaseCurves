# Verbatim chunks of notebook 06 (tag pre-migration). Deleted in migration step 11.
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

times <- seq(0, 168, by = 0.5)

sol_surv    <- solve_full_ode(full_ode_pars_survivor(), times)
sol_nonsurv <- solve_full_ode(full_ode_pars_nonsurvivor(), times)

sim_full <- bind_rows(
  sol_surv %>% mutate(outcome = "survivor"),
  sol_nonsurv %>% mutate(outcome = "non-survivor")
) %>%
  mutate(
    outcome = factor(outcome, levels = c("survivor", "non-survivor")),
    pathogen_log10 = log10(pmax(pathogen, 1))
  )

# 5-panel plot
p1 <- ggplot(sim_full, aes(x = time_hours, y = pathogen_log10, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(y = "Log10 Pathogen", title = "Pathogen Dynamics") + theme_sepsis()

p2 <- ggplot(sim_full, aes(x = time_hours, y = immune, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(y = "Immune Cells (rel.)", title = "Immune Response") + theme_sepsis()

p3 <- ggplot(sim_full, aes(x = time_hours, y = temperature, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(y = "Temperature (C)") + theme_sepsis()

p4 <- ggplot(sim_full, aes(x = time_hours, y = weight, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(y = "Weight (%)") + theme_sepsis()

p5 <- ggplot(sim_full, aes(x = time_hours, y = glucose, colour = outcome)) +
  geom_line(linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (hours)", y = "Glucose (mg/dL)") + theme_sepsis()

(p1 / p2 / p3 / p4 / p5) +
  plot_annotation(title = "Full Mechanistic Model: Forward Simulation")
p_phase1 <- ggplot(sim_full, aes(x = pathogen_log10, y = immune, colour = outcome)) +
  geom_path(linewidth = 1, arrow = arrow(length = unit(0.2, "cm"), type = "closed")) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Log10 Pathogen", y = "Immune Cells",
       title = "Pathogen-Immune Phase Portrait") +
  theme_sepsis()

p_phase2 <- ggplot(sim_full, aes(x = pathogen_log10, y = temperature, colour = outcome)) +
  geom_path(linewidth = 1, arrow = arrow(length = unit(0.2, "cm"), type = "closed")) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Log10 Pathogen", y = "Temperature (C)",
       title = "Pathogen-Temperature Phase Portrait") +
  theme_sepsis()

p_phase1 | p_phase2
# Build Stan data for full model
animals <- sort(unique(vitals$animal_id))
time_points <- sort(unique(vitals$time_hours))
N_animals <- length(animals)
N_time <- length(time_points)

# Observation matrices (same as notebook 05)
obs_temp    <- matrix(0, N_animals, N_time)
obs_weight  <- matrix(0, N_animals, N_time)
obs_glucose <- matrix(0, N_animals, N_time)
obs_mask    <- matrix(0L, N_animals, N_time)

for (i in seq_len(N_animals)) {
  ad <- vitals %>% filter(animal_id == animals[i]) %>% arrange(time_hours)
  for (j in seq_len(N_time)) {
    row <- ad %>% filter(time_hours == time_points[j])
    if (nrow(row) == 1 && !is.na(row$temperature_C)) {
      obs_temp[i, j]    <- row$temperature_C
      obs_weight[i, j]  <- row$weight_pct
      obs_glucose[i, j] <- row$glucose_mgdl
      obs_mask[i, j]    <- 1L
    }
  }
}

# Group assignments
group_vec <- vitals %>%
  distinct(animal_id, outcome) %>%
  arrange(animal_id) %>%
  mutate(g = as.integer(outcome)) %>%
  pull(g)

# Terminal pathogen data (mean log10 CFU across organs)
terminal_matched <- terminal %>%
  mutate(mean_cfu_log10 = rowMeans(select(., starts_with("cfu_")), na.rm = TRUE)) %>%
  arrange(animal_id)

obs_pathogen_log10 <- rep(0, N_animals)
has_pathogen <- rep(0L, N_animals)
obs_immune <- rep(0, N_animals)
has_immune <- rep(0L, N_animals)

for (i in seq_len(N_animals)) {
  term_row <- terminal_matched %>% filter(animal_id == animals[i])
  if (nrow(term_row) == 1) {
    obs_pathogen_log10[i] <- term_row$mean_cfu_log10
    has_pathogen[i] <- 1L
    # Use neutrophil % as immune proxy (scaled)
    obs_immune[i] <- term_row$neutrophils_pct / 10  # scale to ~1-7 range
    has_immune[i] <- 1L
  }
}

stan_data_full <- list(
  N_animals   = N_animals,
  N_time      = N_time,
  N_groups    = 2L,
  group       = group_vec,
  times       = time_points,
  obs_temp    = obs_temp,
  obs_weight  = obs_weight,
  obs_glucose = obs_glucose,
  obs_mask    = obs_mask,
  obs_pathogen_log10 = obs_pathogen_log10,
  has_pathogen       = has_pathogen,
  obs_immune         = obs_immune,
  has_immune         = has_immune,
  baseline_temp    = obs_temp[, 1],
  baseline_weight  = obs_weight[, 1],
  baseline_glucose = obs_glucose[, 1]
)

cat("Full model Stan data prepared.\n")
cat("  With pathogen data:", sum(has_pathogen), "animals\n")
cat("  With immune data:", sum(has_immune), "animals\n")
