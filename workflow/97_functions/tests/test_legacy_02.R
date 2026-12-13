suppressPackageStartupMessages({library(tidyverse); library(patchwork); library(knitr)})

test_that("step 2 functions reproduce the pre-migration notebook", {
  d <- sim_inputs()
  colours <- unlist(d$params$plot$colours); fills <- unlist(d$params$plot$fills)
  old <- run_legacy("legacy_02.R", list(vitals = d$vitals, terminal = d$terminal,
                                        outcome_colours = colours, outcome_fills = fills))
  expect_equal(rates_long(d$vitals), old$env$rates_long)
  expect_equal(terminal_long_cfu(old$env$terminal_mut), old$env$cfu_long)
  expect_equal(terminal_long_immune(old$env$terminal_mut), old$env$immune_long)
  new <- list(plot_rates(rates_long(d$vitals), d$params$s2$smoother_rates, colours),
              plot_temp_glucose(d$vitals, d$params$s2$smoother_correlation, colours),
              plot_terminal(d$terminal, d$params$outcome$levels, fills))
  expect_length(old$plots, 3)
  for (i in 1:3) expect_equal(layer_values(new[[i]]), layer_values(old$plots[[i]]))
  expect_equal(nrow(summarise_by_group_time(d$vitals)), 2 * length(d$params$sim$design$time_hours))
})
