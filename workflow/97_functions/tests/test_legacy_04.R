suppressPackageStartupMessages({library(tidyverse); library(deSolve); library(patchwork)})

test_that("step 4 functions reproduce the pre-migration notebook", {
  d <- sim_inputs()
  colours <- unlist(d$params$plot$colours); s4 <- d$params$s4
  old <- run_legacy("legacy_04.R", list(vitals = d$vitals, outcome_colours = colours))
  expect_identical(simple_ode_pars(s4, "survivor"), old$env$simple_ode_pars_survivor())
  expect_identical(simple_ode_pars(s4, "non-survivor"), old$env$simple_ode_pars_nonsurvivor())

  times <- seq(s4$times$from, s4$times$to, by = s4$times$by)
  means <- vital_group_means(d$vitals)
  expect_equal(means, old$env$group_means)
  expect_equal(run_sensitivity(simple_ode_pars(s4, "survivor"), times, s4), old$env$sens_df)

  for (out in d$params$outcome$levels) {
    dat <- filter(means, outcome == out)
    obs <- sort(unique(means$time_hours))
    x <- log(c(0.2, 0.7, 0.1, 2, 9, 50))
    expect_equal(ode_residuals(x, dat, obs, s4), old$env$ode_residuals(x, dat, obs))
    expect_equal(fit_ode_ls(dat, obs, out, s4), old$env$opt_results[[out]])
  }

  new <- list(plot_forward_sim(old$env$sim_data, colours), plot_sensitivity(old$env$sens_df),
              plot_ode_overlay(means, old$env$sim_data, colours))
  expect_length(old$plots, 3)
  for (i in 1:3) expect_equal(layer_values(new[[i]]), layer_values(old$plots[[i]]))
})
