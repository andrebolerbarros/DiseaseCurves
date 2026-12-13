suppressPackageStartupMessages({library(tidyverse)})
suppressPackageStartupMessages(library(tidyverse))

test_that("plot_posteriors uses the given colour and fill", {
  b <- ggplot_build(plot_posteriors(data.frame(a = c(1, 2, 3)), "a", colour = "#111111", fill = "#222222"))
  expect_equal(unique(b$data[[1]]$fill), "#222222")
  expect_equal(unique(b$data[[2]]$colour), "#111111")
})

test_that("plot_ppc draws at most n_draws lines in the given colour", {
  draws <- matrix(1:12, nrow = 4, dimnames = list(NULL, c("t1", "t2", "t3")))
  b <- ggplot_build(plot_ppc(draws, obs_data = c(1, 2, 3), time = c(0, 6, 12), n_draws = 2, colour = "#111111"))
  expect_equal(length(unique(b$data[[1]]$group)), 2)
  expect_equal(unique(b$data[[1]]$colour), "#111111")
})

test_that("build_obs_matrices gives each vital its own mask and puts 0 where missing", {
  v <- tibble(animal_id = c("b", "a", "a", "b"), time_hours = c(0, 0, 6, 6),
              temperature_C = c(38, 37, NA, 38.5), weight_pct = c(100, 100, 98, NA),
              glucose_mgdl = c(140, 150, NA, NA))
  m <- build_obs_matrices(v)
  expect_equal(m$animals, c("a", "b"))
  expect_equal(m$obs_mask_temp, matrix(c(1L, 1L, 0L, 1L), 2))
  expect_equal(m$obs_mask_weight, matrix(c(1L, 1L, 1L, 0L), 2))
  expect_equal(m$obs_mask_glucose, matrix(c(1L, 1L, 0L, 0L), 2))
  expect_equal(m$obs_temp, matrix(c(37, 38, 0, 38.5), 2))
  expect_equal(m$obs_weight, matrix(c(100, 100, 98, 0), 2))
})

test_that("a vital missing at the first time point stops", {
  v <- tibble(animal_id = "a", time_hours = c(0, 6), temperature_C = c(37, 38),
              weight_pct = c(NA, 90), glucose_mgdl = c(150, 140))
  expect_error(build_obs_matrices(v), "first time point")
})

test_that("rep_columns returns one animal's time points from column-major draws", {
  names <- as.vector(outer(1:3, 1:4, function(i, t) sprintf("x[%d,%d]", i, t)))
  m <- matrix(seq_len(24), 2, dimnames = list(NULL, names))
  expect_equal(colnames(rep_columns(m, 2, 3, 4)), sprintf("x[2,%d]", 1:4))
})

test_that("posterior comparison and Pareto-k counts", {
  d <- as.data.frame(setNames(rep(list(0), 6), paste0(rep(c("log_r_S", "log_K_S", "log_c_S"), each = 2), c("[1]", "[2]"))), check.names = FALSE)
  cmp <- posterior_group_comparison(d)
  expect_equal(cmp$value, rep(1, 6))
  expect_setequal(cmp$group, c("survivor", "non-survivor"))
  expect_equal(pareto_k_counts(c(0.1, 0.5, 0.7, 0.9), c(0.5, 0.7)), c(good = 1L, ok = 1L, bad = 2L))
  expect_length(plot_group_posteriors(cmp, c(survivor = "#111111", "non-survivor" = "#222222"))$layers, 1)
})

test_that("simple-model Stan data is consistent", {
  d <- sim_inputs()
  s <- build_stan_data_simple(d$vitals, t_c = 48)
  expect_equal(s$t_c, 48)
  expect_error(build_stan_data_simple(d$vitals, t_c = 0), "positive")
  expect_equal(dim(s$obs_temp), c(s$N_animals, s$N_time))
  expect_equal(sum(s$obs_mask_temp), sum(!is.na(d$vitals$temperature_C)))
  expect_equal(sum(s$obs_mask_glucose), sum(!is.na(d$vitals$glucose_mgdl)))
  expect_equal(as.vector(table(s$group)), c(12L, 8L))
  expect_false(anyNA(s$obs_weight))
  expect_equal(s$obs_weight[s$obs_mask_weight == 0], rep(0, sum(s$obs_mask_weight == 0)))
})
