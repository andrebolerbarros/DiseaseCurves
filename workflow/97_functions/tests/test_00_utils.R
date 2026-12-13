test_that("load_params merges a directory and rejects duplicates, and an empty directory", {
  d <- withr::local_tempdir()
  expect_error(load_params(d), "No parameter files")
  writeLines("a: 1", file.path(d, "00.yml"))
  writeLines("b: two", file.path(d, "01.yml"))
  expect_equal(load_params(d), list(a = 1L, b = "two"))
  expect_equal(load_params(file.path(d, "01.yml")), list(b = "two"))
  writeLines("a: 3", file.path(d, "02.yml"))
  expect_error(load_params(d), "defined twice")
})

test_that("the shipped parameter files load", {
  p <- load_params(file.path(getOption("project.root"), "config", "params"))
  expect_equal(p$outcome$levels, c("survivor", "non-survivor"))
})

test_that("as_outcome keeps NA and rejects unknown values", {
  lv <- c("survivor", "non-survivor")
  expect_equal(as_outcome(c("non-survivor", NA), lv), factor(c("non-survivor", NA), levels = lv))
  expect_error(as_outcome("dead", lv), "Unknown outcome")
})

test_that("write_tsv and read_tsv round-trip, creating the folder", {
  f <- file.path(withr::local_tempdir(), "sub", "x.tsv")
  df <- data.frame(a = 1:2, b = c("x", NA))
  write_tsv(df, f)
  expect_equal(read_tsv(f), df)
})

test_that("record_check records PASS and WARN, stops on FAIL, and needs a file", {
  f <- file.path(withr::local_tempdir(), "checks.tsv")
  suppressMessages({
    expect_equal(record_check("c1", "one", TRUE, file = f), "PASS")
    expect_equal(record_check("c2", "two", FALSE, on_fail = "warn", file = f), "WARN")
    expect_error(record_check("c1", "one", FALSE, file = f), "failed")
  })
  expect_equal(read_tsv(f)$status, c("WARN", "FAIL"))
  expect_error(record_check("c3", "three", TRUE, file = NULL), "record_check.file")
})

test_that("configured colours match those of the pre-migration plotting script", {
  p <- load_params(file.path(getOption("project.root"), "config", "params"))
  expect_identical(unlist(p$plot$colours), c(survivor = "#2166AC", "non-survivor" = "#B2182B"))
  expect_identical(unlist(p$plot$fills), c(survivor = "#92C5DE", "non-survivor" = "#F4A582"))
})

test_that("theme_sepsis puts the legend at the bottom", {
  suppressPackageStartupMessages(library(ggplot2))
  expect_equal(theme_sepsis()$legend.position, "bottom")
})
