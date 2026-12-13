# Simulated murine CLP sepsis data for development. Settings: config/params/90_simulate.yml (`sim`).
# Functions only: no top-level code that does work. Packages are attached by the caller.
# The order of the random draws fixes the data for a given seed: do not reorder.

draw_uniform <- function(range) runif(1, range[1], range[2])

# Temperature: survivors spike then return to baseline; non-survivors spike then turn hypothermic.
sim_temperature <- function(t_hours, outcome, death_hour = NA, p) {
  t <- t_hours
  baseline <- p$baseline

  if (outcome == "survivor") {
    s <- p$survivor
    peak_time  <- draw_uniform(s$peak_time)
    peak_mag   <- draw_uniform(s$peak_mag)
    decay_rate <- draw_uniform(s$decay_rate)

    temp <- baseline + peak_mag * exp(-decay_rate * (t - peak_time)) *
      pmax(0, 1 - exp(-s$onset_rate * t))
    # Ensure return to baseline
    temp <- baseline + (temp - baseline) * exp(-s$late_decay_rate * pmax(0, t - s$late_start_h))
  } else {
    s <- p$nonsurvivor
    peak_time  <- draw_uniform(s$peak_time)
    peak_mag   <- draw_uniform(s$peak_mag)
    hypo_rate  <- draw_uniform(s$hypo_rate)
    hypo_floor <- draw_uniform(s$hypo_floor)

    fever <- peak_mag * exp(-s$fever_width_rate * abs(t - peak_time))
    hypo <- pmax(0, (baseline - hypo_floor) * (1 - exp(-hypo_rate * pmax(0, t - s$hypo_start_h))))

    temp <- baseline + fever - hypo

    # Censor after death
    if (!is.na(death_hour)) {
      temp[t > death_hour] <- NA
    }
  }

  round(temp + rnorm(length(t), 0, p$noise_sd), 1)
}

# Weight (% of baseline): survivors lose then recover; non-survivors keep losing.
sim_weight <- function(t_hours, outcome, death_hour = NA, p) {
  t <- t_hours

  if (outcome == "survivor") {
    s <- p$survivor
    nadir_time <- draw_uniform(s$nadir_time)
    max_loss   <- draw_uniform(s$max_loss)
    recovery   <- draw_uniform(s$recovery)

    wt_pct <- 100 - max_loss * (1 - exp(-s$onset_rate * t)) * exp(-recovery * pmax(0, t - nadir_time))
    # Ensure recovery trend
    wt_pct <- pmin(s$max_pct, wt_pct + s$rebound_factor * pmax(0, t - nadir_time) * recovery)
  } else {
    s <- p$nonsurvivor
    loss_rate <- draw_uniform(s$loss_rate)
    max_loss  <- draw_uniform(s$max_loss)

    wt_pct <- 100 - max_loss * (1 - exp(-loss_rate * t / 24))

    if (!is.na(death_hour)) {
      wt_pct[t > death_hour] <- NA
    }
  }

  wt_pct <- wt_pct + rnorm(length(t), 0, p$noise_sd)
  round(pmax(p$bounds[1], pmin(p$bounds[2], wt_pct)), 1)
}

# Glucose (mg/dL): survivors have a transient dip; non-survivors become progressively hypoglycaemic.
sim_glucose <- function(t_hours, outcome, death_hour = NA, p) {
  t <- t_hours
  baseline <- draw_uniform(p$baseline)

  if (outcome == "survivor") {
    s <- p$survivor
    nadir_time <- draw_uniform(s$nadir_time)
    nadir_drop <- draw_uniform(s$nadir_drop)
    recovery   <- draw_uniform(s$recovery)

    gluc <- baseline - nadir_drop * exp(-0.5 * ((t - nadir_time) / s$nadir_width_h)^2) +
      recovery * pmax(0, t - nadir_time)
    gluc <- pmin(baseline + s$cap_above_baseline, gluc)
  } else {
    s <- p$nonsurvivor
    drop_rate <- draw_uniform(s$drop_rate)   # mg/dL per hour
    floor_val <- draw_uniform(s$floor)

    gluc <- pmax(floor_val, baseline - drop_rate * t)

    if (!is.na(death_hour)) {
      gluc[t > death_hour] <- NA
    }
  }

  gluc <- gluc + rnorm(length(t), 0, p$noise_sd)
  round(pmax(p$min, gluc), 0)
}

# log10 CFU per organ at sacrifice.
sim_cfu <- function(outcome, p) {
  ranges <- if (outcome == "survivor") p$survivor else p$nonsurvivor
  sapply(names(ranges), function(organ) round(draw_uniform(ranges[[organ]]), 1))
}

# Immune populations (% of live cells) at sacrifice.
sim_immune <- function(outcome, p) {
  ranges <- if (outcome == "survivor") p$survivor else p$nonsurvivor
  as_tibble(lapply(ranges, function(r) round(draw_uniform(r), 1)))
}

# One row per animal: outcome, sex, cage, body weight and death time.
simulate_design <- function(p) {
  d <- p$design
  n_nonsurv <- d$n_animals - d$n_survivors
  death_hours <- sort(sample(as.numeric(seq(d$death_hours$from, d$death_hours$to, by = d$death_hours$by)),
                             n_nonsurv, replace = FALSE))

  tibble(
    animal_id  = sprintf("M%02d", seq_len(d$n_animals)),
    outcome    = c(rep("survivor", d$n_survivors), rep("non-survivor", n_nonsurv)),
    sex        = sample(d$sexes, d$n_animals, replace = TRUE),
    cage       = rep(seq_len(d$n_cages), each = d$animals_per_cage),
    weight_g   = rnorm(d$n_animals, mean = d$body_weight_g$mean, sd = d$body_weight_g$sd),
    death_hour = c(rep(NA, d$n_survivors), death_hours)
  )
}

# Longitudinal vital parameters, one row per animal and time point.
simulate_vitals <- function(animal_info, p) {
  time_hours <- as.numeric(p$design$time_hours)
  animal_info %>%
    rowwise() %>%
    do({
      row <- .
      tibble(
        animal_id  = row$animal_id,
        outcome    = row$outcome,
        time_hours = time_hours,
        time_days  = time_hours / 24,
        temperature_C = sim_temperature(time_hours, row$outcome, row$death_hour, p$temperature),
        weight_pct    = sim_weight(time_hours, row$outcome, row$death_hour, p$weight),
        glucose_mgdl  = sim_glucose(time_hours, row$outcome, row$death_hour, p$glucose)
      )
    }) %>%
    ungroup()
}

# CFU and immune cells, one row per animal.
simulate_terminal <- function(animal_info, p) {
  end_hour <- max(as.numeric(p$design$time_hours))
  animal_info %>%
    rowwise() %>%
    do({
      row <- .
      cfu_vals <- sim_cfu(row$outcome, p$cfu_log10)
      immune_vals <- sim_immune(row$outcome, p$immune_pct)

      tibble(
        animal_id = row$animal_id,
        outcome   = row$outcome,
        sacrifice_hour = ifelse(is.na(row$death_hour), end_hour, row$death_hour),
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
}

# All three tables, reproducible from p$seed.
simulate_all <- function(p) {
  set.seed(p$seed)
  animal_info <- simulate_design(p)
  vitals <- simulate_vitals(animal_info, p)
  terminal <- simulate_terminal(animal_info, p)
  list(animal_info = animal_info, vitals = vitals, terminal = terminal)
}

# Stops when `dir` is the real-data folder or lies inside it (Q1). Both are relative to `root`.
check_not_rawdata <- function(dir, rawdata, root) {
  full <- function(x) paste0(sub("/+$", "", normalizePath(file.path(root, x), mustWork = FALSE)), "/")
  if (startsWith(full(dir), full(rawdata))) {
    stop("Refusing to write simulated data into the real-data folder: ", dir, call. = FALSE)
  }
  invisible(dir)
}

# Writes the Excel workbooks and CSV copies to `p$output$out_dir` below `root`.
write_simulated <- function(x, p, root) {
  o <- p$output
  out_dir <- file.path(root, o$out_dir)
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

  wb_vitals <- createWorkbook()
  addWorksheet(wb_vitals, "animal_info")
  addWorksheet(wb_vitals, "vital_parameters")
  addWorksheet(wb_vitals, "README")
  writeData(wb_vitals, "animal_info", x$animal_info)
  writeData(wb_vitals, "vital_parameters", x$vitals)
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
  saveWorkbook(wb_vitals, file.path(out_dir, o$vitals_xlsx), overwrite = TRUE)

  wb_terminal <- createWorkbook()
  addWorksheet(wb_terminal, "terminal_measurements")
  addWorksheet(wb_terminal, "README")
  writeData(wb_terminal, "terminal_measurements", x$terminal)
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
  saveWorkbook(wb_terminal, file.path(out_dir, o$terminal_xlsx), overwrite = TRUE)

  write_csv(x$vitals, file.path(out_dir, o$vitals_csv))
  write_csv(x$terminal, file.path(out_dir, o$terminal_csv))
  write_csv(x$animal_info, file.path(out_dir, o$animals_csv))
  invisible(x)
}
