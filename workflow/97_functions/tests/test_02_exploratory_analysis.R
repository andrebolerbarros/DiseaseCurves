suppressPackageStartupMessages({library(tidyverse); library(patchwork)})
suppressPackageStartupMessages(library(tidyverse))
cols  <- c(survivor = "#111111", "non-survivor" = "#222222")
fills <- c(survivor = "#333333", "non-survivor" = "#444444")
d <- tibble(animal_id = rep(c("a", "b"), each = 3), outcome = rep(names(cols), each = 3),
            time_hours = rep(c(0, 6, 12), 2), value = 1:6, parameter = "p")

test_that("plot_trajectories uses the given colours, with and without group means", {
  p <- plot_trajectories(d, ylab = "y", colours = cols)
  expect_length(p$layers, 4)
  expect_setequal(ggplot_build(p)$data[[1]]$colour, unname(cols))
  expect_length(plot_trajectories(d, ylab = "y", show_mean = FALSE, colours = cols)$layers, 2)
})

test_that("plot_vitals_panel uses the given colours and fills", {
  b <- suppressWarnings(ggplot_build(plot_vitals_panel(d, colours = cols, fills = fills)))
  expect_setequal(b$data[[1]]$colour, unname(cols))
  expect_setequal(b$data[[2]]$fill, unname(fills))
})

test_that("group summaries, rates and terminal long tables have the expected shape", {
  d <- sim_inputs()
  s <- summarise_by_group_time(d$vitals)
  expect_equal(nrow(s), 2 * length(d$params$sim$design$time_hours))
  expect_false(anyNA(rates_long(d$vitals)$rate))
  expect_length(unique(rates_long(d$vitals)$parameter), 3)
  expect_equal(nrow(terminal_long_cfu(d$terminal)), 5 * nrow(d$terminal))
  expect_setequal(terminal_long_immune(d$terminal)$cell_type, c("neutrophils", "macrophages", "t_cells", "b_cells"))
})

test_that("exploratory plots build", {
  d <- sim_inputs()
  colours <- unlist(d$params$plot$colours)
  plots <- list(plot_rates(rates_long(d$vitals), d$params$s2$smoother_rates, colours),
                plot_temp_glucose(d$vitals, d$params$s2$smoother_correlation, colours),
                plot_terminal(d$terminal, d$params$outcome$levels, unlist(d$params$plot$fills)))
  for (p in plots) expect_s3_class(p, "ggplot")
  for (p in plots[1:2]) expect_silent(suppressMessages(suppressWarnings(ggplot_build(p))))
})
