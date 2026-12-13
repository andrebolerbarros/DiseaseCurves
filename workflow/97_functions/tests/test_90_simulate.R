suppressPackageStartupMessages({library(tidyverse); library(openxlsx)})
root <- getOption("project.root")
p <- load_params(file.path(root, "config", "params", "90_simulate.yml"))$sim

test_that("the new simulator gives the same three tables as the pre-migration script", {
  old <- new.env()
  sys.source(file.path(root, "workflow", "97_functions", "tests", "legacy", "legacy_90.R"), old)
  new <- simulate_all(p)
  expect_identical(new$animal_info, old$animal_info)
  expect_identical(new$vitals, old$vitals_long)
  expect_identical(new$terminal, old$terminal_data)
})

test_that("death censors non-survivors and leaves survivors complete", {
  set.seed(1)
  t <- c(0, 48, 96)
  for (f in list(list(sim_temperature, p$temperature), list(sim_weight, p$weight), list(sim_glucose, p$glucose))) {
    expect_equal(is.na(f[[1]](t, "non-survivor", 48, f[[2]])), c(FALSE, FALSE, TRUE))
    expect_false(anyNA(f[[1]](t, "survivor", NA, f[[2]])))
  }
})

test_that("terminal draws stay inside the configured ranges", {
  set.seed(1)
  cfu <- sim_cfu("non-survivor", p$cfu_log10)
  expect_named(cfu, c("blood", "spleen", "liver", "kidney", "lung"))
  expect_true(cfu[["blood"]] >= 4 && cfu[["blood"]] <= 7)
  expect_true(sim_immune("survivor", p$immune_pct)$neutrophils_pct <= 35)
  expect_true(draw_uniform(c(2, 3)) >= 2)
})

test_that("write_simulated writes every file below the given root", {
  d <- withr::local_tempdir()
  x <- simulate_all(p)
  write_simulated(x, p, d)
  expect_length(list.files(file.path(d, p$output$raw_dir)), 2)
  expect_length(list.files(file.path(d, p$output$sim_dir)), 5)
  back <- read.xlsx(file.path(d, p$output$raw_dir, p$output$vitals_xlsx), sheet = "vital_parameters")
  expect_equal(nrow(back), nrow(x$vitals))
})
