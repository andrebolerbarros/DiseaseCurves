suppressPackageStartupMessages({library(tidyverse); library(openxlsx)})
root <- getOption("project.root")
p <- load_params(file.path(root, "config", "params", "90_simulate.yml"))$sim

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
  expect_length(list.files(file.path(d, p$output$out_dir)), 5)
  back <- read.xlsx(file.path(d, p$output$out_dir, p$output$vitals_xlsx), sheet = "vital_parameters")
  expect_equal(nrow(back), nrow(x$vitals))
})

test_that("the real-data folder and anything inside it is refused", {
  d <- withr::local_tempdir()
  expect_error(check_not_rawdata("data/00_rawdata", "data/00_rawdata", d), "Refusing")
  expect_error(check_not_rawdata("data/00_rawdata/sim", "data/00_rawdata/", d), "Refusing")
  expect_silent(check_not_rawdata("data/00_rawdata_sim", "data/00_rawdata", d))
  expect_silent(check_not_rawdata(p$output$out_dir, "data/00_rawdata", d))
})
