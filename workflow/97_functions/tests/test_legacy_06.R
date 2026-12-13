suppressPackageStartupMessages({library(tidyverse); library(deSolve); library(patchwork)})

test_that("step 6 functions reproduce the pre-migration notebook", {
  d <- sim_inputs()
  colours <- unlist(d$params$plot$colours); s6 <- d$params$s6
  old <- run_legacy("legacy_06.R", list(vitals = d$vitals, terminal = d$terminal, outcome_colours = colours))
  expect_identical(full_ode_pars(s6, "survivor"), old$env$full_ode_pars_survivor())
  expect_identical(full_ode_pars(s6, "non-survivor"), old$env$full_ode_pars_nonsurvivor())
  times <- seq(s6$times$from, s6$times$to, by = s6$times$by)
  expect_equal(solve_full_ode(full_ode_pars(s6, "survivor"), times, s6$P0, s6$I0), old$env$sol_surv)
  expect_equal(build_stan_data_full(d$vitals, d$terminal, s6$terminal), old$env$stan_data_full)

  new <- list(plot_full_forward_sim(old$env$sim_full, colours), plot_phase_portraits(old$env$sim_full, colours))
  expect_length(old$plots, 2)
  for (i in 1:2) expect_equal(layer_values(new[[i]]), layer_values(old$plots[[i]]))
})
