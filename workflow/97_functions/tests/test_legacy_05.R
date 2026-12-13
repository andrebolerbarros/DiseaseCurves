suppressPackageStartupMessages(library(tidyverse))

test_that("step 5 builds the same Stan data as the pre-migration notebook", {
  d <- sim_inputs()
  old <- run_legacy("legacy_05.R", list(vitals = d$vitals))
  expect_identical(build_stan_data_simple(d$vitals), old$env$stan_data)
})
