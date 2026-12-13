suppressPackageStartupMessages({library(tidyverse); library(openxlsx)})
root <- getOption("project.root")
params <- load_params(file.path(root, "config", "params"))
s1 <- params$s1
lv <- params$outcome$levels

# Two animals, rows out of time order, with missing and implausible values.
tiny <- function() {
  d <- withr::local_tempdir(.local_envir = parent.frame())
  animals <- data.frame(animal_id = c("M1", "M2"), outcome = lv, sex = c("F", "M"), cage = c(1, 1),
                        weight_g = c(24, 26), death_hour = c(NA, 12))
  vitals <- data.frame(animal_id = rep(c("M1", "M2"), each = 3), outcome = rep(lv, each = 3),
                       time_hours = c(12, 0, 6, 0, 6, 12), time_days = c(12, 0, 6, 0, 6, 12) / 24,
                       temperature_C = c(38, 37, 43, 37, 24, NA), weight_pct = c(95, 100, 98, 100, 49, NA),
                       glucose_mgdl = c(150, 160, 401, 170, 5, NA))
  write.xlsx(list(animal_info = animals, vital_parameters = vitals), file.path(d, s1$vitals_file))
  write.xlsx(list(terminal_measurements = data.frame(animal_id = c("M1", "M2"), outcome = lv, cfu_blood_log10 = c(1, 5))),
             file.path(d, s1$terminal_file))
  d
}

test_that("write_prepared writes the four outputs", {
  raw <- read_raw_vitals(tiny(), s1)
  v <- derive_vitals(clean_vitals(raw$vitals, s1, lv))
  d <- withr::local_tempdir()
  write_prepared(v, vitals_to_long(v, params$vitals$labels), read_raw_terminal(tiny(), s1),
                 clean_animal_info(raw$animals, lv), d, s1)
  expect_setequal(list.files(d), unlist(s1$outputs))
})

test_that("flags, summary, derived values and long labels are as expected", {
  raw <- read_raw_vitals(tiny(), s1)
  v <- clean_vitals(raw$vitals, s1, lv)
  expect_equal(prep_summary(v), list(n_flagged = 2L, n_missing = 1L))
  d <- derive_vitals(v)
  expect_equal(d$temp_change[d$animal_id == "M1"], c(0, 6, 1))
  expect_equal(d$temp_rate[d$animal_id == "M1"], c(NA, 1, -5 / 6))
  expect_equal(unique(vitals_to_long(d, params$vitals$labels)$parameter), unname(unlist(params$vitals$labels)))
  expect_s3_class(clean_animal_info(raw$animals, lv)$sex, "factor")
  expect_equal(outside_range(c(1, 5, NA), c(2, 6)), c(TRUE, FALSE, FALSE))
})

test_that("a missing input file stops with its path", {
  d <- withr::local_tempdir()
  expect_error(read_raw_vitals(d, s1), "Input file not found")
  expect_error(read_raw_terminal(d, s1), "terminal_measurements.xlsx")
})
