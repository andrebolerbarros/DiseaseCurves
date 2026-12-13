suppressPackageStartupMessages({library(tidyverse); library(nlme); library(patchwork)})

# Data following the three model forms, so that every fit converges (the simulated data do not: Q12).
model_like <- function(params) {
  set.seed(1)
  time_hours <- c(0, 6, 12, 24, 48, 72, 96, 120, 168)
  expand_grid(i = 1:12, time_hours = time_hours) %>%
    mutate(animal_id = sprintf("A%02d", i),
           outcome = factor(params$outcome$levels[1 + (i > 6)], levels = params$outcome$levels),
           t = time_hours / 24, n = outcome == "non-survivor", u = rnorm(12)[i],
           temperature_C = 37 + 0.2 * u + (ifelse(n, 1.5, 2.5) + 0.2 * u) * exp(-0.5 * t) * (1 - exp(-2 * t)) + rnorm(n(), 0, 0.05),
           weight_pct = 100 + 0.5 * u - (ifelse(n, 18, 10) + u) * (1 - exp(-ifelse(n, 0.8, 0.5) * t)) + rnorm(n(), 0, 0.2),
           glucose_mgdl = 160 + 3 * u - (ifelse(n, 70, 30) + 2 * u) * (1 - exp(-ifelse(n, 0.5, 0.3) * t)) + rnorm(n(), 0, 1)) %>%
    select(animal_id, outcome, time_hours, temperature_C, weight_pct, glucose_mgdl)
}

test_that("step 3 functions reproduce the pre-migration fits and predictions", {
  d <- sim_inputs()
  d$vitals <- model_like(d$params)
  colours <- unlist(d$params$plot$colours)
  old <- run_legacy("legacy_03.R", list(vitals = d$vitals, outcome_colours = colours))
  s3 <- d$params$s3
  models <- suppressMessages(suppressWarnings(
    lapply(c(temperature = "temperature", weight = "weight", glucose = "glucose"),
           function(v) fit_vital_nlme(d$vitals, v, s3))))
  olds <- list(temperature = old$env$temp_model, weight = old$env$weight_model, glucose = old$env$glucose_model)
  coefs <- function(m) if (inherits(m, "list")) lapply(m, coef) else fixef(m)
  for (v in names(models)) {
    expect_identical(class(models[[v]]), class(olds[[v]]))
    expect_equal(coefs(models[[v]]), coefs(olds[[v]]))
  }
  pred <- build_population_predictions(models, s3$grid_hours, d$params$outcome$levels)
  expect_equal(as.data.frame(lapply(pred, unname)), as.data.frame(lapply(old$env$predictions, unname)))
  expect_error(vital_model_spec("x"), "Unknown vital")
})
