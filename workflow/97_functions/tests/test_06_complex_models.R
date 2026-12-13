suppressPackageStartupMessages({library(tidyverse); library(deSolve)})

test_that("full_sepsis_ode gives the hand-computed derivative without pathogen", {
  p <- full_ode_pars_survivor()
  d <- full_sepsis_ode(0, c(P = 0, I = 1, T = 37, W = 100, G = 160), p)[[1]]
  demand <- 50 * 0.5 / (0.5 + 1e5 + 1e-6)
  expect_equal(unname(d), c(0, 0.1 - 0.1, 1.5 * 1 / 2, 0, -demand))
})

test_that("the non-survivor full-model defaults differ where intended", {
  s <- full_ode_pars_survivor(); n <- full_ode_pars_nonsurvivor()
  expect_setequal(names(s)[unlist(s) != unlist(n)],
                  c("alpha_P", "beta_I", "d_I", "gamma_W", "delta_W", "eta_G", "kappa_G"))
})

test_that("solve_full_ode returns the named states from their initial values", {
  out <- solve_full_ode(full_ode_pars_survivor(), times = 0:2)
  expect_named(out, c("time_hours", "pathogen", "immune", "temperature", "weight", "glucose"))
  expect_equal(unlist(out[1, ], use.names = FALSE), c(0, 1e3, 0.5, 37, 100, 160))
})
