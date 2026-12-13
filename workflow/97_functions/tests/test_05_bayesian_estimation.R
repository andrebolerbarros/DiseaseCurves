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
