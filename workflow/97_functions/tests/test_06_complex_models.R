suppressPackageStartupMessages({library(patchwork)})
suppressPackageStartupMessages({library(tidyverse); library(deSolve); library(posterior)})
s6 <- load_params(file.path(getOption("project.root"), "config", "params"))$s6

test_that("full_sepsis_ode gives the hand-computed derivative without pathogen", {
  p <- full_ode_pars(s6, "survivor")
  d <- full_sepsis_ode(0, c(P = 0, I = 1, T = 37, W = 100, G = 160), p)[[1]]
  demand <- 50 * 0.5 / (0.5 + 1e5 + 1e-6)
  expect_equal(unname(d), c(0, 0.1 - 0.1, 1.5 * 1 / 2, 0, -demand))
})

test_that("the non-survivor full-model defaults differ where intended", {
  s <- full_ode_pars(s6, "survivor"); n <- full_ode_pars(s6, "non-survivor")
  expect_setequal(names(s)[unlist(s) != unlist(n)],
                  c("alpha_P", "beta_I", "d_I", "gamma_W", "delta_W", "eta_G", "kappa_G"))
})

test_that("solve_full_ode returns the named states from their initial values", {
  out <- solve_full_ode(full_ode_pars(s6, "survivor"), times = 0:2, P0 = 1e3, I0 = 0.5)
  expect_named(out, c("time_hours", "pathogen", "immune", "temperature", "weight", "glucose"))
  expect_equal(unlist(out[1, ], use.names = FALSE), c(0, 1e3, 0.5, 37, 100, 160))
})

test_that("terminal_observations averages CFU, scales immune cells and flags absent animals", {
  term <- tibble(animal_id = "a", cfu_x = 2, cfu_y = 4, neutrophils_pct = 30)
  o <- terminal_observations(term, c("a", "b"), s6$terminal)
  expect_equal(o$obs_pathogen_log10, c(3, 0))
  expect_equal(o$obs_immune, c(3, 0))
  expect_equal(o$has_pathogen, c(1L, 0L))
})

test_that("an unknown group stops and predict_outcome is still a placeholder", {
  expect_error(full_ode_pars(s6, "x"), "No parameters")
  fake <- list(draws = function() posterior::as_draws_df(matrix(1:4, 2, dimnames = list(NULL, c("a", "b")))))
  invisible(capture.output(r <- predict_outcome(NULL, fake, NULL)))
  expect_true(is.na(r$p_survivor))
  expect_equal(r$n_draws_used, 2)
})

test_that("full-model Stan data and plots", {
  d <- sim_inputs()
  s6 <- d$params$s6
  s <- build_stan_data_full(d$vitals, d$terminal, s6$terminal)
  expect_equal(sum(s$has_pathogen), nrow(d$terminal))
  expect_equal(length(s$baseline_temp), s$N_animals)
  sim <- solve_full_ode(full_ode_pars(s6, "survivor"), 0:24, s6$P0, s6$I0) %>%
    mutate(outcome = "survivor", pathogen_log10 = log10(pmax(pathogen, 1)))
  colours <- unlist(d$params$plot$colours)
  expect_s3_class(plot_full_forward_sim(sim, colours), "ggplot")
  expect_s3_class(plot_phase_portraits(sim, colours), "ggplot")
})
