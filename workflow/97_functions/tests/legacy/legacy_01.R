# Verbatim chunks of notebook 01 (tag pre-migration). Needs raw_dir and processed_dir. Deleted in migration step 11.
# Read vital parameters
vitals_file <- file.path(raw_dir, "vital_parameters.xlsx")
animal_info <- read.xlsx(vitals_file, sheet = "animal_info") %>% as_tibble()
vitals_raw  <- read.xlsx(vitals_file, sheet = "vital_parameters") %>% as_tibble()

# Read terminal measurements
terminal_file <- file.path(raw_dir, "terminal_measurements.xlsx")
terminal_raw <- read.xlsx(terminal_file, sheet = "terminal_measurements") %>% as_tibble()

cat("Animals:", nrow(animal_info), "\n")
cat("Vital records:", nrow(vitals_raw), "\n")
cat("Terminal records:", nrow(terminal_raw), "\n")
vitals_clean <- vitals_raw %>%
  mutate(
    animal_id     = as.character(animal_id),
    outcome       = factor(outcome, levels = c("survivor", "non-survivor")),
    time_hours    = as.numeric(time_hours),
    time_days     = as.numeric(time_days),
    temperature_C = as.numeric(temperature_C),
    weight_pct    = as.numeric(weight_pct),
    glucose_mgdl  = as.numeric(glucose_mgdl)
  )

# Check for physiologically implausible values
vitals_clean <- vitals_clean %>%
  mutate(
    temp_flag    = !is.na(temperature_C) & (temperature_C < 25 | temperature_C > 42),
    weight_flag  = !is.na(weight_pct) & (weight_pct < 50 | weight_pct > 110),
    glucose_flag = !is.na(glucose_mgdl) & (glucose_mgdl < 10 | glucose_mgdl > 400)
  )

n_flagged <- sum(vitals_clean$temp_flag | vitals_clean$weight_flag |
                 vitals_clean$glucose_flag, na.rm = TRUE)
n_missing <- sum(is.na(vitals_clean$temperature_C) | is.na(vitals_clean$weight_pct) |
                 is.na(vitals_clean$glucose_mgdl))

cat("Flagged values:", n_flagged, "\n")
cat("Missing values:", n_missing, "(expected for non-survivors after death)\n")
vitals_derived <- vitals_clean %>%
  group_by(animal_id) %>%
  arrange(time_hours) %>%
  mutate(
    # Change from baseline
    temp_change    = temperature_C - first(temperature_C),
    weight_change  = weight_pct - first(weight_pct),
    glucose_change = glucose_mgdl - first(glucose_mgdl),

    # Rate of change (per hour)
    temp_rate    = (temperature_C - lag(temperature_C)) /
                   (time_hours - lag(time_hours)),
    weight_rate  = (weight_pct - lag(weight_pct)) /
                   (time_hours - lag(time_hours)),
    glucose_rate = (glucose_mgdl - lag(glucose_mgdl)) /
                   (time_hours - lag(time_hours))
  ) %>%
  ungroup()
vitals_long <- vitals_derived %>%
  select(animal_id, outcome, time_hours, temperature_C, weight_pct, glucose_mgdl) %>%
  pivot_longer(
    cols = c(temperature_C, weight_pct, glucose_mgdl),
    names_to = "parameter", values_to = "value"
  ) %>%
  mutate(parameter = recode(parameter,
    temperature_C = "Temperature (C)",
    weight_pct    = "Weight (% baseline)",
    glucose_mgdl  = "Glucose (mg/dL)"
  ))

dir.create(processed_dir, recursive = TRUE, showWarnings = FALSE)

write_csv(vitals_derived, file.path(processed_dir, "master_vitals.csv"))
write_csv(vitals_long, file.path(processed_dir, "master_vitals_long.csv"))
write_csv(terminal_raw %>% as_tibble(), file.path(processed_dir, "master_terminal.csv"))
write_csv(animal_info, file.path(processed_dir, "animal_info.csv"))

cat("Processed data saved to:", processed_dir, "\n")
