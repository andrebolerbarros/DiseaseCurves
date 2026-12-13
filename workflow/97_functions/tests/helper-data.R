# Inputs for step tests: the simulated data passed through step 1, as later notebooks read it.
sim_inputs <- function() {
  suppressPackageStartupMessages(library(tidyverse))
  params <- load_params(file.path(getOption("project.root"), "config", "params"))
  lv <- params$outcome$levels
  x <- simulate_all(params$sim)
  v <- derive_vitals(clean_vitals(x$vitals, params$s1, lv))
  d <- withr::local_tempdir()
  write_prepared(v, vitals_to_long(v, params$vitals$labels), x$terminal,
                 clean_animal_info(x$animal_info, lv), d, params$s1)
  read <- function(k) read_csv(file.path(d, params$s1$outputs[[k]]), show_col_types = FALSE)
  vitals <- read("vitals") %>% mutate(outcome = factor(outcome, levels = lv))
  vitals_long <- read("vitals_long") %>% mutate(outcome = factor(outcome, levels = lv))
  list(params = params, vitals = vitals, vitals_long = vitals_long,
       terminal = read("terminal"), animals = read("animals"))
}

# Data following the three phenomenological model forms, so that every fit converges (simulated data: Q12).
model_like <- function(params) {
  set.seed(1)
  time_hours <- c(0, 6, 12, 24, 48, 72, 96, 120, 168)
  expand_grid(i = 1:12, time_hours = time_hours) %>%
    mutate(animal_id = sprintf("A%02d", i),
           outcome = factor(params$outcome$levels[1 + (i > 6)], levels = params$outcome$levels),
           t = time_hours / 24, n = outcome == "non-survivor", u = rnorm(12)[i],
           temperature_C = 37 + 0.2 * u + (ifelse(n, 1.5, 2.5) + 0.2 * u) * exp(-0.5 * t) * (1 - exp(-2 * t)) -
             n * 7 * plogis((t - 1.7) / 0.4) + rnorm(n(), 0, 0.05),
           weight_pct = 100 + 0.5 * u - (ifelse(n, 18, 10) + u) * (1 - exp(-ifelse(n, 0.8, 0.5) * t)) + rnorm(n(), 0, 0.2),
           glucose_mgdl = 160 + 3 * u - (ifelse(n, 70, 30) + 2 * u) * (1 - exp(-ifelse(n, 0.5, 0.3) * t)) + rnorm(n(), 0, 1)) %>%
    select(animal_id, outcome, time_hours, temperature_C, weight_pct, glucose_mgdl)
}
