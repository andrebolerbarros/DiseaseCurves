suppressPackageStartupMessages({library(patchwork)})
suppressPackageStartupMessages({library(tidyverse); library(deSolve); library(posterior)})
s6 <- load_params(file.path(getOption("project.root"), "config", "params"))$s6

test_that("full_sepsis_ode matches the equations of full_sepsis.stan", {
  p <- full_ode_pars(s6, "survivor")
  d <- full_sepsis_ode(0, c(P = p$h_P, I = 1, T = 37, W = 90, G = 160), p)[[1]]
  x1 <- 1 / 2                      # P = h_P
  x2 <- 1e4 / (1e4 + 1000 * 1e4)   # P / (P + rho h_P)
  # r_P 0.3, K_P 1e8, alpha_P 0.3 (per cell); s_I 0.1, beta_I 2, h_I 1e5, d_I 0.1
  # alpha_T 0.1, f_T 2.5, H_T 8.5; k_W 0.03, L_W 35; k_G 0.04, L_G 120
  expect_equal(unname(d), c(0.3 * 1e4 * (1 - 1e4 / 1e8) - 0.3 * 1 * 1e4,
                            0.1 + 2 * 1e4 / (1e4 + 1e5) - 0.1,
                            0.1 * (37 + 2.5 * x1 - 8.5 * x2 - 37),
                            0.03 * (100 - 35 * x1 - 90),
                            0.04 * (160 - 120 * x1 - 160)))
  expect_false(any(c("gamma_W", "delta_W", "eta_G", "kappa_G", "h_T", "h_W", "h_G", "g_T", "k_T", "phi") %in% names(p)))
})

test_that("the non-survivor full-model defaults differ where intended", {
  s <- full_ode_pars(s6, "survivor"); n <- full_ode_pars(s6, "non-survivor")
  expect_setequal(names(s)[unlist(s) != unlist(n)],
                  c("alpha_P", "beta_I", "d_I"))
})

test_that("the vitals stay bounded and non-survivors become hypothermic (D15)", {
  for (g in c("survivor", "non-survivor")) {
    o <- solve_full_ode(full_ode_pars(s6, g), seq(0, 168, 1), s6$P0, s6$I0)
    expect_gt(min(o$weight), 0);  expect_lte(max(o$weight), 100 + 1e-6)
    expect_gt(min(o$glucose), 0); expect_lte(max(o$glucose), 160 + 1e-6)
    expect_gt(min(o$temperature), 25); expect_lt(max(o$temperature), 42)
  }
  n <- solve_full_ode(full_ode_pars(s6, "non-survivor"), seq(0, 168, 1), s6$P0, s6$I0)
  expect_lt(min(n$temperature), 34)   # falls below baseline at a very high load
})

test_that("solve_full_ode returns the named states from their initial values", {
  out <- solve_full_ode(full_ode_pars(s6, "survivor"), times = 0:2, P0 = 1e3, I0 = 0.5)
  expect_named(out, c("time_hours", "pathogen", "immune", "temperature", "weight", "glucose"))
  expect_equal(unlist(out[1, ], use.names = FALSE), c(0, 1e3, 0.5, 37, 100, 160))
})

test_that("terminal_observations averages CFU, scales immune cells and flags absent animals", {
  term <- tibble(animal_id = "a", cfu_x = 2, cfu_y = 4, neutrophils_pct = 30, sacrifice_hour = 54)
  o <- terminal_observations(term, c("a", "b"), s6$terminal)
  expect_equal(o$obs_pathogen_log10, c(3, 0))
  expect_equal(o$obs_immune, c(3, 0))
  expect_equal(o$has_pathogen, c(1L, 0L))
  expect_equal(o$sacrifice_time, c(54, 0))
  term$sacrifice_hour <- NA
  expect_error(terminal_observations(term, "a", s6$terminal), "No sacrifice time")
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
  s <- build_stan_data_full(d$vitals, d$terminal, s6$terminal, rho = 1000)
  expect_equal(s$rho, 1000)
  expect_error(build_stan_data_full(d$vitals, d$terminal, s6$terminal, rho = -1), "positive")
  expect_equal(sum(s$has_pathogen), nrow(d$terminal))
  expect_equal(length(s$baseline_temp), s$N_animals)
  sim <- solve_full_ode(full_ode_pars(s6, "survivor"), 0:24, s6$P0, s6$I0) %>%
    mutate(outcome = "survivor", pathogen_log10 = log10(pmax(pathogen, 1)))
  colours <- unlist(d$params$plot$colours)
  expect_s3_class(plot_full_forward_sim(sim, colours), "ggplot")
  expect_s3_class(plot_phase_portraits(sim, colours), "ggplot")
})
