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
