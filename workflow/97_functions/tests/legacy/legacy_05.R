# Verbatim chunks of notebook 05 (tag pre-migration). Deleted in migration step 11.
# Get unique animals and time points
animals <- sort(unique(vitals$animal_id))
time_points <- sort(unique(vitals$time_hours))

N_animals <- length(animals)
N_time    <- length(time_points)

# Create lookup
animal_lookup <- tibble(animal_id = animals, idx = seq_along(animals))
group_lookup  <- vitals %>%
  distinct(animal_id, outcome) %>%
  mutate(group = as.integer(outcome))  # 1 = survivor, 2 = non-survivor

# Build observation matrices
obs_temp    <- matrix(NA, N_animals, N_time)
obs_weight  <- matrix(NA, N_animals, N_time)
obs_glucose <- matrix(NA, N_animals, N_time)
obs_mask    <- matrix(0L, N_animals, N_time)

for (i in seq_len(N_animals)) {
  animal_data <- vitals %>%
    filter(animal_id == animals[i]) %>%
    arrange(time_hours)

  for (j in seq_len(N_time)) {
    row <- animal_data %>% filter(time_hours == time_points[j])
    if (nrow(row) == 1) {
      if (!is.na(row$temperature_C)) {
        obs_temp[i, j]    <- row$temperature_C
        obs_weight[i, j]  <- row$weight_pct
        obs_glucose[i, j] <- row$glucose_mgdl
        obs_mask[i, j]    <- 1L
      }
    }
  }
}

# Replace remaining NAs with 0 (Stan doesn't handle NA; mask handles missingness)
obs_temp[is.na(obs_temp)]       <- 0
obs_weight[is.na(obs_weight)]   <- 0
obs_glucose[is.na(obs_glucose)] <- 0

# Baselines (time = 0)
baseline_temp    <- obs_temp[, 1]
baseline_weight  <- obs_weight[, 1]
baseline_glucose <- obs_glucose[, 1]

# Group assignments
group_vec <- group_lookup$group[match(animals, group_lookup$animal_id)]

# Assemble Stan data list
stan_data <- list(
  N_animals   = N_animals,
  N_time      = N_time,
  N_groups    = 2L,
  group       = group_vec,
  times       = time_points,
  obs_temp    = obs_temp,
  obs_weight  = obs_weight,
  obs_glucose = obs_glucose,
  obs_mask    = obs_mask,
  baseline_temp    = baseline_temp,
  baseline_weight  = baseline_weight,
  baseline_glucose = baseline_glucose
)

cat("Stan data prepared:\n")
cat("  Animals:", N_animals, "\n")
cat("  Time points:", N_time, "\n")
cat("  Observed cells:", sum(obs_mask), "/", N_animals * N_time, "\n")
