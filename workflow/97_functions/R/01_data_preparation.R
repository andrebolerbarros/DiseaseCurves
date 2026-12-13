# Step 1: read the raw workbooks, type and flag, derive variables, save.
# Functions only: no top-level code that does work. Packages are attached by the caller.

require_file <- function(path) {
  if (!file.exists(path)) {
    stop("Input file not found: ", path,
         "\nRun workflow/99_scripts/90_simulate_data.R, or put your data files in that folder.", call. = FALSE)
  }
  path
}

# Sheets `animals` and `vitals` of the vital-parameter workbook.
read_raw_vitals <- function(dir, p) {
  f <- require_file(file.path(dir, p$vitals_file))
  list(animals = as_tibble(read.xlsx(f, sheet = p$sheets$animals)),
       vitals  = as_tibble(read.xlsx(f, sheet = p$sheets$vitals)))
}

read_raw_terminal <- function(dir, p) {
  f <- require_file(file.path(dir, p$terminal_file))
  as_tibble(read.xlsx(f, sheet = p$sheets$terminal))
}

# TRUE where a value is present and outside [range[1], range[2]].
outside_range <- function(x, range) !is.na(x) & (x < range[1] | x > range[2])

clean_vitals <- function(vitals_raw, p, outcome_levels) {
  r <- p$plausible_ranges
  vitals_raw %>%
    mutate(
      animal_id     = as.character(animal_id),
      outcome       = factor(outcome, levels = outcome_levels),
      time_hours    = as.numeric(time_hours),
      time_days     = as.numeric(time_days),
      temperature_C = as.numeric(temperature_C),
      weight_pct    = as.numeric(weight_pct),
      glucose_mgdl  = as.numeric(glucose_mgdl),
      temp_flag     = outside_range(temperature_C, r$temperature_C),
      weight_flag   = outside_range(weight_pct, r$weight_pct),
      glucose_flag  = outside_range(glucose_mgdl, r$glucose_mgdl)
    )
}

clean_animal_info <- function(animal_info, outcome_levels) {
  animal_info %>%
    mutate(
      animal_id = as.character(animal_id),
      outcome   = factor(outcome, levels = outcome_levels),
      sex       = factor(sex),
      cage      = as.integer(cage)
    )
}

# Rows flagged as implausible, and rows with a missing vital (expected after death).
prep_summary <- function(vitals) {
  list(
    n_flagged = sum(vitals$temp_flag | vitals$weight_flag | vitals$glucose_flag, na.rm = TRUE),
    n_missing = sum(is.na(vitals$temperature_C) | is.na(vitals$weight_pct) | is.na(vitals$glucose_mgdl))
  )
}

# Change from baseline and rate of change per hour, within each animal.
derive_vitals <- function(vitals) {
  vitals %>%
    group_by(animal_id) %>%
    arrange(time_hours) %>%
    mutate(
      temp_change    = temperature_C - first(temperature_C),
      weight_change  = weight_pct - first(weight_pct),
      glucose_change = glucose_mgdl - first(glucose_mgdl),
      temp_rate    = (temperature_C - lag(temperature_C)) / (time_hours - lag(time_hours)),
      weight_rate  = (weight_pct - lag(weight_pct)) / (time_hours - lag(time_hours)),
      glucose_rate = (glucose_mgdl - lag(glucose_mgdl)) / (time_hours - lag(time_hours))
    ) %>%
    ungroup()
}

# One row per animal, time and parameter; `labels` maps column names to plot labels.
vitals_to_long <- function(vitals, labels) {
  labels <- unlist(labels)
  vitals %>%
    select(animal_id, outcome, time_hours, all_of(names(labels))) %>%
    pivot_longer(cols = all_of(names(labels)), names_to = "parameter", values_to = "value") %>%
    mutate(parameter = unname(labels[parameter]))
}

write_prepared <- function(vitals, vitals_long, terminal, animals, dir, p) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  write_csv(vitals,      file.path(dir, p$outputs$vitals))
  write_csv(vitals_long, file.path(dir, p$outputs$vitals_long))
  write_csv(terminal,    file.path(dir, p$outputs$terminal))
  write_csv(animals,     file.path(dir, p$outputs$animals))
  invisible(dir)
}
