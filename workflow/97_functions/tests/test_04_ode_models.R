suppressPackageStartupMessages({library(tidyverse); library(patchwork)})
suppressPackageStartupMessages({library(tidyverse); library(deSolve)})
s4 <- load_params(file.path(getOption("project.root"), "config", "params"))$s4

test_that("simple_sepsis_ode gives the hand-computed derivative", {
  p <- simple_ode_pars(s4, "survivor")
  # r_S 0.25, K_S 0.6, c_S 0.4, t_c 48; alpha_T 0.1, a_T 15, b_T 24; k_W 0.03, L_W 40; k_G 0.04, L_G 160
  d <- simple_sepsis_ode(48, c(S = 0.3, T = 38, W = 90, G = 150), p)[[1]]
  expect_equal(unname(d), c(0.25 * 0.3 * 0.5 - 0.4 * 0.5 * 0.3,
                            0.1 * (37 + 4.5 - 2.16 - 38),
                            0.03 * (100 - 12 - 90),
                            0.04 * (160 - 48 - 150)))
  # the clearance ramp is zero at t = 0
  d0 <- simple_sepsis_ode(0, c(S = 0.3, T = 37, W = 100, G = 160), p)[[1]]
  expect_equal(unname(d0[1]), 0.25 * 0.3 * 0.5)
})

test_that("the vitals stay bounded for any severity in [0, K_S] (D15)", {
  for (g in c("survivor", "non-survivor")) {
    p <- simple_ode_pars(s4, g)
    out <- solve_simple_ode(p, seq(0, 168, by = 1), s4$S0)
    expect_gt(min(out$temperature), 25); expect_lt(max(out$temperature), 42)
    expect_gt(min(out$weight), 0);       expect_lte(max(out$weight), 100 + 1e-6)
    expect_gt(min(out$glucose), -1);     expect_lte(max(out$glucose), 160 + 1e-6)
  }
})

test_that("the non-survivor defaults differ where intended", {
  s <- simple_ode_pars(s4, "survivor"); n <- simple_ode_pars(s4, "non-survivor")
  expect_setequal(names(s)[unlist(s) != unlist(n)], c("r_S", "K_S", "c_S"))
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
  # r_S, K_S and c_S are fitted, so the groups differ only in a parameter outside the fit: give one a different k_W
  p <- s4
  p$parameters[["non-survivor"]]$k_W <- 0.2
  expect_false(isTRUE(all.equal(ode_residuals(x, means, 0:48, p, "survivor"),
                                ode_residuals(x, means, 0:48, p, "non-survivor"))))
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
