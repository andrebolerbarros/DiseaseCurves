suppressPackageStartupMessages({library(tidyverse); library(patchwork)})
suppressPackageStartupMessages({library(tidyverse); library(deSolve)})
s4 <- load_params(file.path(getOption("project.root"), "config", "params"))$s4

test_that("simple_sepsis_ode gives the hand-computed derivative", {
  p <- simple_ode_pars(s4, "survivor")
  d <- simple_sepsis_ode(0, c(S = 0.3, T = 38, W = 90, G = 150), p)[[1]]
  # r_S 0.15, K_S 0.6, c_S 0.12; alpha_T 0.05, beta_T 3; gamma_W 8, delta_W 0.03; eta_G 40, kappa_G 0.04
  expect_equal(unname(d), c(0.15 * 0.3 * 0.5 - 0.12 * 0.3, -0.05 + 0.9, -2.4 + 0.03 * 10 * 0.7, -12 + 0.4))
})

test_that("the non-survivor defaults differ where intended", {
  s <- simple_ode_pars(s4, "survivor"); n <- simple_ode_pars(s4, "non-survivor")
  expect_setequal(names(s)[unlist(s) != unlist(n)], c("r_S", "K_S", "c_S", "gamma_W", "delta_W", "eta_G", "kappa_G"))
})

test_that("solve_simple_ode starts at the baselines", {
  out <- solve_simple_ode(simple_ode_pars(s4, "survivor"), times = 0:2, S0 = 0.01)
  expect_named(out, c("time_hours", "severity", "temperature", "weight", "glucose"))
  expect_equal(unlist(out[1, ], use.names = FALSE), c(0, 0.01, 37, 100, 160))
})

test_that("plot_ode_fit uses the given colours, with and without observations", {
  out <- solve_simple_ode(simple_ode_pars(s4, "survivor"), times = 0:2, S0 = 0.01)
  cols <- c(survivor = "#111111")
  expect_length(plot_ode_fit(out, colours = cols, line_colour = "#222222")$layers, 1)
  obs <- tibble(time_hours = 0, value = 37, parameter = "Temperature (C)")
  b <- ggplot_build(plot_ode_fit(out, obs, "survivor", colours = cols, line_colour = "#222222"))
  expect_equal(unique(b$data[[1]]$colour), "#222222")
  expect_equal(unique(b$data[[2]]$colour), "#111111")
})

test_that("residuals start from the defaults of the group being fitted", {
  means <- data.frame(temp_mean = 37, wt_mean = 100, gluc_mean = 160)
  x <- log(unlist(simple_ode_pars(s4, "survivor")[unlist(s4$optim$parameters)], use.names = FALSE))
  expect_false(isTRUE(all.equal(ode_residuals(x, means, 0:48, s4, "survivor"),
                                ode_residuals(x, means, 0:48, s4, "non-survivor"))))
})

test_that("an unknown group stops", {
  expect_error(simple_ode_pars(s4, "x"), "No parameters")
})

test_that("ode_residuals returns the penalty when the solver fails", {
  p <- s4
  p$parameters$survivor$r_S <- NULL
  p$optim$parameters <- list()
  means <- data.frame(temp_mean = 37, wt_mean = 100, gluc_mean = 160)
  expect_equal(suppressWarnings(ode_residuals(numeric(0), means, 0:1, p, "survivor")), p$optim$failure_penalty)
})

test_that("sensitivity, group means, least squares and ODE plots", {
  d <- sim_inputs()
  s4 <- d$params$s4
  colours <- unlist(d$params$plot$colours)
  times <- seq(0, 168, by = 6)
  sens <- run_sensitivity(simple_ode_pars(s4, "survivor"), times, s4)
  expect_equal(nrow(sens), 6 * 5 * length(times))

  means <- vital_group_means(d$vitals)
  dat <- filter(means, outcome == "survivor")
  obs <- sort(unique(means$time_hours))
  init <- log(unlist(simple_ode_pars(s4, "survivor")[unlist(s4$optim$parameters)], use.names = FALSE))
  p <- s4
  p$optim$maxit <- 20
  fit <- fit_ode_ls(dat, obs, "survivor", p)
  expect_length(fit$par, 6)
  expect_lte(fit$value, ode_residuals(init, dat, obs, p, "survivor"))

  sim <- solve_simple_ode(simple_ode_pars(s4, "survivor"), times, s4$S0) %>% mutate(outcome = "survivor")
  for (g in list(plot_forward_sim(sim, colours), plot_sensitivity(sens), plot_ode_overlay(means, sim, colours))) {
    expect_s3_class(g, "ggplot")
  }
})
