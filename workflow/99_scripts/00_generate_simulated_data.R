#!/usr/bin/env Rscript
# =============================================================================
# 00_generate_simulated_data.R
# Generate realistic simulated sepsis data for model development
#
# This script creates synthetic data mimicking a murine CLP (cecal ligation
# and puncture) sepsis model. Data is saved as Excel files in data/01_raw/
# and data/03_simulated/.
#
# The simulated trajectories are based on published sepsis dynamics:
#   - Survivors: acute response followed by recovery
#   - Non-survivors: progressive deterioration
# =============================================================================

library(tidyverse)
library(openxlsx)

set.seed(42)

# --- Project paths -----------------------------------------------------------
project_root <- here::here()
if (!dir.exists(file.path(project_root, "data"))) {
  # Fallback: find project root by looking for README.md
  project_root <- dirname(rstudioapi::getSourceEditorContext()$path)
  project_root <- file.path(project_root, "..", "..")
}

raw_dir  <- file.path(project_root, "data", "01_raw")
sim_dir  <- file.path(project_root, "data", "03_simulated")
dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(sim_dir, recursive = TRUE, showWarnings = FALSE)

# =============================================================================
# 1. Experimental Design
# =============================================================================

n_animals    <- 20
n_survivors  <- 12
n_nonsurv    <- n_animals - n_survivors

# Time points (hours post-CLP)
time_hours <- c(0, 6, 12, 24, 48, 72, 96, 120, 168)
time_days  <- time_hours / 24

# Animal IDs and outcome assignment
animal_ids <- sprintf("M%02d", 1:n_animals)
outcomes   <- c(rep("survivor", n_survivors), rep("non-survivor", n_nonsurv))

# Death times for non-survivors (hours) - staggered between 48-144h
death_hours <- sort(sample(seq(48, 144, by = 6), n_nonsurv, replace = FALSE))

animal_info <- tibble(
  animal_id  = animal_ids,
  outcome    = outcomes,
  sex        = sample(c("M", "F"), n_animals, replace = TRUE),
  cage       = rep(1:5, each = 4),
  weight_g   = rnorm(n_animals, mean = 25, sd = 2),
  death_hour = c(rep(NA, n_survivors), death_hours)
)

# =============================================================================
# 2. Trajectory Simulation Functions
# =============================================================================

# --- Temperature (degrees C) ---
# Baseline: ~37.0 C
# Survivors: spike to ~38-39 C at 6-12h, then return to baseline by 72-120h
# Non-survivors: initial spike, then progressive hypothermia to ~30-32 C

sim_temperature <- function(t_hours, outcome, death_hour = NA, noise_sd = 0.3) {
  t <- t_hours
  n <- length(t)
  baseline <- 37.0

  if (outcome == "survivor") {
    # Acute fever phase + recovery
    peak_time  <- runif(1, 6, 18)
    peak_mag   <- runif(1, 1.0, 2.5)
    decay_rate <- runif(1, 0.02, 0.05)

    temp <- baseline + peak_mag * exp(-decay_rate * (t - peak_time)) *
      pmax(0, 1 - exp(-0.5 * t))
    # Ensure return to baseline
    temp <- baseline + (temp - baseline) * exp(-0.01 * pmax(0, t - 48))
  } else {
    # Initial fever then hypothermia
    peak_time  <- runif(1, 6, 18)
    peak_mag   <- runif(1, 1.5, 3.0)
    hypo_rate  <- runif(1, 0.03, 0.08)
    hypo_floor <- runif(1, 29, 32)

    # Fever phase
    fever <- peak_mag * exp(-0.1 * abs(t - peak_time))
    # Hypothermia phase (kicks in after ~24h)
    hypo <- pmax(0, (baseline - hypo_floor) * (1 - exp(-hypo_rate * pmax(0, t - 24))))

    temp <- baseline + fever - hypo

    # Censor after death
    if (!is.na(death_hour)) {
      temp[t > death_hour] <- NA
    }
  }

  temp <- temp + rnorm(n, 0, noise_sd)
  return(round(temp, 1))
}

# --- Weight (% of baseline) ---
# Survivors: lose 5-15%, recover by day 5-7
# Non-survivors: progressive loss up to 20-30%

sim_weight <- function(t_hours, outcome, baseline_wt, death_hour = NA, noise_sd = 1.5) {
  t <- t_hours
  n <- length(t)

  if (outcome == "survivor") {
    nadir_time <- runif(1, 24, 72)
    max_loss   <- runif(1, 5, 15)  # percent
    recovery   <- runif(1, 0.01, 0.03)

    wt_pct <- 100 - max_loss * (1 - exp(-0.05 * t)) * exp(-recovery * pmax(0, t - nadir_time))
    # Ensure recovery trend
    wt_pct <- pmin(100, wt_pct + 0.5 * pmax(0, t - nadir_time) * recovery)
  } else {
    loss_rate  <- runif(1, 0.08, 0.2)
    max_loss   <- runif(1, 18, 30)

    wt_pct <- 100 - max_loss * (1 - exp(-loss_rate * t / 24))

    if (!is.na(death_hour)) {
      wt_pct[t > death_hour] <- NA
    }
  }

  wt_pct <- wt_pct + rnorm(n, 0, noise_sd)
  wt_pct <- pmax(60, pmin(105, wt_pct))  # physiological bounds
  return(round(wt_pct, 1))
}

# --- Glucose (mg/dL) ---
# Baseline: ~140-180 mg/dL
# Survivors: transient hypoglycemia at 12-24h, then recovery
# Non-survivors: progressive hypoglycemia

sim_glucose <- function(t_hours, outcome, death_hour = NA, noise_sd = 12) {
  t <- t_hours
  n <- length(t)
  baseline <- runif(1, 140, 180)

  if (outcome == "survivor") {
    nadir_time <- runif(1, 12, 36)
    nadir_drop <- runif(1, 30, 60)
    recovery   <- runif(1, 0.02, 0.06)

    gluc <- baseline - nadir_drop * exp(-0.5 * ((t - nadir_time) / 12)^2) +
      recovery * pmax(0, t - nadir_time)
    gluc <- pmin(baseline + 10, gluc)  # cap at slightly above baseline
  } else {
    drop_rate <- runif(1, 0.5, 1.5)  # mg/dL per hour
    floor_val <- runif(1, 30, 60)

    gluc <- baseline - drop_rate * t
    gluc <- pmax(floor_val, gluc)

    if (!is.na(death_hour)) {
      gluc[t > death_hour] <- NA
    }
  }

  gluc <- gluc + rnorm(n, 0, noise_sd)
  gluc <- pmax(20, gluc)  # physiological minimum
  return(round(gluc, 0))
}

# --- CFU (log10 CFU/g tissue) ---
# Only measured at sacrifice (terminal or endpoint)
# Survivors at endpoint: low/cleared
# Non-survivors at death: high

sim_cfu <- function(outcome, organs = c("blood", "spleen", "liver", "kidney", "lung")) {
  if (outcome == "survivor") {
    cfu <- sapply(organs, function(o) {
      base <- switch(o,
        blood  = runif(1, 0, 2),
        spleen = runif(1, 1, 3),
        liver  = runif(1, 0.5, 2.5),
        kidney = runif(1, 0, 2),
        lung   = runif(1, 0.5, 2.5)
      )
      return(round(base, 1))
    })
  } else {
    cfu <- sapply(organs, function(o) {
      base <- switch(o,
        blood  = runif(1, 4, 7),
        spleen = runif(1, 5, 8),
        liver  = runif(1, 4, 7),
        kidney = runif(1, 3, 6),
        lung   = runif(1, 4, 7)
      )
      return(round(base, 1))
    })
  }
  return(cfu)
}

# --- Immune cells (% of live cells by flow cytometry) ---
# Measured at sacrifice
# Key populations: neutrophils, macrophages, T cells, B cells

sim_immune <- function(outcome) {
  if (outcome == "survivor") {
    tibble(
      neutrophils_pct = round(runif(1, 15, 35), 1),
      macrophages_pct = round(runif(1, 8, 20), 1),
      t_cells_pct     = round(runif(1, 20, 40), 1),
      b_cells_pct     = round(runif(1, 15, 30), 1)
    )
  } else {
    tibble(
      neutrophils_pct = round(runif(1, 35, 70), 1),
      macrophages_pct = round(runif(1, 15, 35), 1),
      t_cells_pct     = round(runif(1, 5, 15), 1),
      b_cells_pct     = round(runif(1, 5, 15), 1)
    )
  }
}

# =============================================================================
# 3. Generate Full Dataset
# =============================================================================

# --- Longitudinal vital parameters ---
vitals_long <- animal_info %>%
  rowwise() %>%
  do({
    row <- .
    tibble(
      animal_id  = row$animal_id,
      outcome    = row$outcome,
      time_hours = time_hours,
      time_days  = time_days,
      temperature_C   = sim_temperature(time_hours, row$outcome, row$death_hour),
      weight_pct      = sim_weight(time_hours, row$outcome, row$weight_g, row$death_hour),
      glucose_mgdl    = sim_glucose(time_hours, row$outcome, row$death_hour)
    )
  }) %>%
  ungroup()

# --- Terminal measurements (CFU and immune cells) ---
organs <- c("blood", "spleen", "liver", "kidney", "lung")

terminal_data <- animal_info %>%
  rowwise() %>%
  do({
    row <- .
    cfu_vals <- sim_cfu(row$outcome, organs)
    immune_vals <- sim_immune(row$outcome)

    tibble(
      animal_id = row$animal_id,
      outcome   = row$outcome,
      sacrifice_hour = ifelse(is.na(row$death_hour), max(time_hours), row$death_hour),
      cfu_blood_log10  = cfu_vals["blood"],
      cfu_spleen_log10 = cfu_vals["spleen"],
      cfu_liver_log10  = cfu_vals["liver"],
      cfu_kidney_log10 = cfu_vals["kidney"],
      cfu_lung_log10   = cfu_vals["lung"],
      neutrophils_pct  = immune_vals$neutrophils_pct,
      macrophages_pct  = immune_vals$macrophages_pct,
      t_cells_pct      = immune_vals$t_cells_pct,
      b_cells_pct      = immune_vals$b_cells_pct
    )
  }) %>%
  ungroup()

# =============================================================================
# 4. Save as Excel Files
# =============================================================================

# --- Workbook 1: Vital parameters (longitudinal) ---
wb_vitals <- createWorkbook()
addWorksheet(wb_vitals, "animal_info")
addWorksheet(wb_vitals, "vital_parameters")
addWorksheet(wb_vitals, "README")

writeData(wb_vitals, "animal_info", animal_info)
writeData(wb_vitals, "vital_parameters", vitals_long)
writeData(wb_vitals, "README", tibble(
  field = c("animal_id", "outcome", "time_hours", "time_days",
            "temperature_C", "weight_pct", "glucose_mgdl"),
  description = c(
    "Unique mouse identifier (M01-M20)",
    "Experimental outcome: survivor or non-survivor",
    "Hours post-CLP (cecal ligation and puncture)",
    "Days post-CLP",
    "Body temperature in degrees Celsius",
    "Body weight as percentage of baseline (day 0 = 100%)",
    "Blood glucose in mg/dL"
  )
))

saveWorkbook(wb_vitals, file.path(raw_dir, "vital_parameters.xlsx"), overwrite = TRUE)
saveWorkbook(wb_vitals, file.path(sim_dir, "vital_parameters_simulated.xlsx"), overwrite = TRUE)

# --- Workbook 2: Terminal measurements (CFU + immune) ---
wb_terminal <- createWorkbook()
addWorksheet(wb_terminal, "terminal_measurements")
addWorksheet(wb_terminal, "README")

writeData(wb_terminal, "terminal_measurements", terminal_data)
writeData(wb_terminal, "README", tibble(
  field = c("cfu_*_log10", "neutrophils_pct", "macrophages_pct",
            "t_cells_pct", "b_cells_pct", "sacrifice_hour"),
  description = c(
    "Log10 CFU per gram of tissue at sacrifice",
    "Neutrophils as % of live CD45+ cells (flow cytometry)",
    "Macrophages as % of live CD45+ cells (flow cytometry)",
    "T cells (CD3+) as % of live CD45+ cells",
    "B cells (CD19+) as % of live CD45+ cells",
    "Hour of sacrifice (death or endpoint)"
  )
))

saveWorkbook(wb_terminal, file.path(raw_dir, "terminal_measurements.xlsx"), overwrite = TRUE)
saveWorkbook(wb_terminal, file.path(sim_dir, "terminal_measurements_simulated.xlsx"), overwrite = TRUE)

# --- Also save as CSV for convenience ---
write_csv(vitals_long, file.path(sim_dir, "vitals_long.csv"))
write_csv(terminal_data, file.path(sim_dir, "terminal_data.csv"))
write_csv(animal_info, file.path(sim_dir, "animal_info.csv"))

cat("Simulated data generated successfully!\n")
cat("  Raw Excel:  ", raw_dir, "\n")
cat("  Simulated:  ", sim_dir, "\n")
cat("  Animals:    ", n_animals, "(", n_survivors, "survivors,", n_nonsurv, "non-survivors)\n")
cat("  Time points:", length(time_hours), "\n")
