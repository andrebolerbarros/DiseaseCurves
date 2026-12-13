suppressPackageStartupMessages({library(tidyverse); library(nlme)})
test_that("double_exp_curve and sigmoid_decline match hand-computed values", {
  expect_equal(double_exp_curve(0, baseline = 37, A = 2, alpha = 1, B = 0.5, beta = 1), 38.5)
  expect_equal(sigmoid_decline(10, baseline = 100, delta = 20, k = 1, t_half = 10), 90)
})

test_that("fits converge on model-shaped data and give one curve per outcome", {
  params <- load_params(file.path(getOption("project.root"), "config", "params"))
  vitals <- model_like(params)
  models <- suppressMessages(suppressWarnings(
    sapply(c("temperature", "weight", "glucose"), function(v) fit_vital_nlme(vitals, v, params$s3), simplify = FALSE)))
  pred <- build_population_predictions(models, params$s3$grid_hours, params$outcome$levels)
  expect_equal(nrow(pred), 2 * 169)
  expect_false(anyNA(pred))
  expect_s3_class(models$temperature, "nlme")
  end <- pred[pred$time_hours == 168, ]
  expect_lt(end$temp_pred[end$outcome == "non-survivor"], 32)   # delayed drop of non-survivors
  expect_gt(end$temp_pred[end$outcome == "survivor"], 36)
  p <- plot_phenom_fit(vitals, pred, "temperature_C", "temp_pred", "T", "T", unlist(params$plot$colours))
  expect_length(ggplot_build(p)$data, 2)
})

test_that("a failed prediction stops and names the vital", {
  params <- load_params(file.path(getOption("project.root"), "config", "params"))
  expect_error(build_population_predictions(list(temperature = "x", weight = "x", glucose = "x"),
                                            params$s3$grid_hours, params$outcome$levels),
               "Prediction failed for temperature")
})

test_that("an unknown vital stops", {
  expect_error(vital_model_spec("x"), "Unknown vital")
})
