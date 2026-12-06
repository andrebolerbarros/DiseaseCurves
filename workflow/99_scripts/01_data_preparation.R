#!/usr/bin/env Rscript
# =============================================================================
# 01_data_preparation.R
# Read raw Excel data, clean, validate, and produce a master CSV
#
# Input:  data/01_raw/*.xlsx
# Output: data/02_processed/master_vitals.csv
#         data/02_processed/master_terminal.csv
#         data/02_processed/master_combined.csv
# =============================================================================

library(tidyverse)
library(openxlsx)

# --- Project paths -----------------------------------------------------------
project_root <- here::here()
raw_dir       <- file.path(project_root, "data", "01_raw")
processed_dir <- file.path(project_root, "data", "02_processed")
output_dir    <- file.path(project_root, "workflow", "01_data_preparation")

dir.create(processed_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# =============================================================================
# 1. Read Excel Files
# =============================================================================

cat("Reading raw data...\n")

# Vital parameters
vitals_file <- file.path(raw_dir, "vital_parameters.xlsx")
if (!file.exists(vitals_file)) {
  stop("Vital parameters Excel file not found at: ", vitals_file,
       "\nRun 00_generate_simulated_data.R first, or place your data files in data/01_raw/")
}

animal_info <- read.xlsx(vitals_file, sheet = "animal_info")
vitals_raw  <- read.xlsx(vitals_file, sheet = "vital_parameters")

# Terminal measurements
terminal_file <- file.path(raw_dir, "terminal_measurements.xlsx")
terminal_raw <- if (file.exists(terminal_file)) {
  read.xlsx(terminal_file, sheet = "terminal_measurements")
} else {
  warning("Terminal measurements file not found, skipping.")
  NULL
}

cat("  Animals: ", nrow(animal_info), "\n")
cat("  Vital records: ", nrow(vitals_raw), "\n")
if (!is.null(terminal_raw)) cat("  Terminal records: ", nrow(terminal_raw), "\n")

# =============================================================================
# 2. Clean and Validate
# =============================================================================

# --- Vital parameters ---
vitals_clean <- vitals_raw %>%
  as_tibble() %>%
  mutate(
    animal_id    = as.character(animal_id),
    outcome      = factor(outcome, levels = c("survivor", "non-survivor")),
    time_hours   = as.numeric(time_hours),
    time_days    = as.numeric(time_days),
    temperature_C = as.numeric(temperature_C),
    weight_pct    = as.numeric(weight_pct),
    glucose_mgdl  = as.numeric(glucose_mgdl)
  ) %>%
  # Flag physiologically implausible values

  mutate(
    temp_flag    = temperature_C < 25 | temperature_C > 42,
    weight_flag  = weight_pct < 50 | weight_pct > 110,
    glucose_flag = glucose_mgdl < 10 | glucose_mgdl > 400
  )

# Report flagged values
n_flagged <- vitals_clean %>%
  filter(temp_flag | weight_flag | glucose_flag) %>%
  nrow()

if (n_flagged > 0) {
  cat("  WARNING:", n_flagged, "records flagged for implausible values.\n")
}

# --- Terminal measurements ---
if (!is.null(terminal_raw)) {
  terminal_clean <- terminal_raw %>%
    as_tibble() %>%
    mutate(
      animal_id = as.character(animal_id),
      outcome   = factor(outcome, levels = c("survivor", "non-survivor"))
    )
}

# --- Animal info ---
animal_clean <- animal_info %>%
  as_tibble() %>%
  mutate(
    animal_id = as.character(animal_id),
    outcome   = factor(outcome, levels = c("survivor", "non-survivor")),
    sex       = factor(sex),
    cage      = as.integer(cage)
  )

# =============================================================================
# 3. Compute Derived Variables
# =============================================================================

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
                   (time_hours - lag(time_hours)),

    # Normalised (z-score within animal)
    temp_z    = scale(temperature_C)[, 1],
    weight_z  = scale(weight_pct)[, 1],
    glucose_z = scale(glucose_mgdl)[, 1]
  ) %>%
  ungroup()

# =============================================================================
# 4. Pivot to Long Format (for multi-parameter plotting)
# =============================================================================

vitals_long <- vitals_derived %>%
  select(animal_id, outcome, time_hours, time_days,
         temperature_C, weight_pct, glucose_mgdl) %>%
  pivot_longer(
    cols      = c(temperature_C, weight_pct, glucose_mgdl),
    names_to  = "parameter",
    values_to = "value"
  ) %>%
  mutate(
    parameter = recode(parameter,
      temperature_C = "Temperature (C)",
      weight_pct    = "Weight (% baseline)",
      glucose_mgdl  = "Glucose (mg/dL)"
    )
  )

# =============================================================================
# 5. Combine with Terminal Data
# =============================================================================

if (!is.null(terminal_raw)) {
  master_combined <- vitals_derived %>%
    left_join(terminal_clean, by = c("animal_id", "outcome"), suffix = c("", ".term"))
} else {
  master_combined <- vitals_derived
}

# =============================================================================
# 6. Save Processed Data
# =============================================================================

write_csv(vitals_derived, file.path(processed_dir, "master_vitals.csv"))
write_csv(vitals_long,    file.path(processed_dir, "master_vitals_long.csv"))
write_csv(animal_clean,   file.path(processed_dir, "animal_info.csv"))
if (!is.null(terminal_raw)) {
  write_csv(terminal_clean, file.path(processed_dir, "master_terminal.csv"))
  write_csv(master_combined, file.path(processed_dir, "master_combined.csv"))
}

# --- Summary report ---
summary_report <- list(
  n_animals     = nrow(animal_clean),
  n_survivors   = sum(animal_clean$outcome == "survivor"),
  n_nonsurv     = sum(animal_clean$outcome == "non-survivor"),
  n_timepoints  = length(unique(vitals_derived$time_hours)),
  timepoints    = sort(unique(vitals_derived$time_hours)),
  n_flagged     = n_flagged,
  missing_vitals = sum(is.na(vitals_derived$temperature_C) |
                       is.na(vitals_derived$weight_pct) |
                       is.na(vitals_derived$glucose_mgdl))
)

saveRDS(summary_report, file.path(output_dir, "data_summary.rds"))

cat("\nData preparation complete!\n")
cat("  Output directory:", processed_dir, "\n")
cat("  Files created:\n")
cat("    - master_vitals.csv\n")
cat("    - master_vitals_long.csv\n")
cat("    - animal_info.csv\n")
if (!is.null(terminal_raw)) {
  cat("    - master_terminal.csv\n")
  cat("    - master_combined.csv\n")
}
