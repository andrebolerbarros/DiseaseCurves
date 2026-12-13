suppressPackageStartupMessages({library(tidyverse); library(deSolve)})

test_that("simple_sepsis_ode gives the hand-computed derivative", {
  p <- simple_ode_pars_survivor()
  d <- simple_sepsis_ode(0, c(S = 0.3, T = 38, W = 90, G = 150), p)[[1]]
  # r_S 0.15, K_S 0.6, c_S 0.12; alpha_T 0.05, beta_T 3; gamma_W 8, delta_W 0.03; eta_G 40, kappa_G 0.04
  expect_equal(unname(d), c(0.15 * 0.3 * 0.5 - 0.12 * 0.3, -0.05 + 0.9, -2.4 + 0.03 * 10 * 0.7, -12 + 0.4))
})

test_that("the non-survivor defaults differ where intended", {
  s <- simple_ode_pars_survivor(); n <- simple_ode_pars_nonsurvivor()
  expect_setequal(names(s)[unlist(s) != unlist(n)], c("r_S", "K_S", "c_S", "gamma_W", "delta_W", "eta_G", "kappa_G"))
})

test_that("solve_simple_ode starts at the baselines", {
  out <- solve_simple_ode(simple_ode_pars_survivor(), times = 0:2)
  expect_named(out, c("time_hours", "severity", "temperature", "weight", "glucose"))
  expect_equal(unlist(out[1, ], use.names = FALSE), c(0, 0.01, 37, 100, 160))
})

test_that("plot_ode_fit uses the given colours, with and without observations", {
  out <- solve_simple_ode(simple_ode_pars_survivor(), times = 0:2)
  cols <- c(survivor = "#111111")
  expect_length(plot_ode_fit(out, colours = cols, line_colour = "#222222")$layers, 1)
  obs <- tibble(time_hours = 0, value = 37, parameter = "Temperature (C)")
  b <- ggplot_build(plot_ode_fit(out, obs, "survivor", colours = cols, line_colour = "#222222"))
  expect_equal(unique(b$data[[1]]$colour), "#222222")
  expect_equal(unique(b$data[[2]]$colour), "#111111")
})
