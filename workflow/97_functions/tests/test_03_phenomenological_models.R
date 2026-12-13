test_that("double_exp_curve and sigmoid_decline match hand-computed values", {
  expect_equal(double_exp_curve(0, baseline = 37, A = 2, alpha = 1, B = 0.5, beta = 1), 38.5)
  expect_equal(sigmoid_decline(10, baseline = 100, delta = 20, k = 1, t_half = 10), 90)
})
