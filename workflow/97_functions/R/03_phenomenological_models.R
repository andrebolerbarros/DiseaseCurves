# Functions only: no top-level code that does work. Packages are attached by the caller.

#' Double-exponential disease curve
#'
#' Models an acute response (rise) followed by resolution or deterioration.
#' y(t) = baseline + A * exp(-alpha * t) - B * exp(-beta * t)
#'
#' @param t Time vector
#' @param baseline Baseline value
#' @param A Amplitude of acute phase
#' @param alpha Decay rate of acute phase
#' @param B Amplitude of resolution/deterioration
#' @param beta Rate of resolution/deterioration
double_exp_curve <- function(t, baseline, A, alpha, B, beta) {
  baseline + A * exp(-alpha * t) - B * exp(-beta * t)
}

#' Sigmoidal deterioration curve (for non-survivors)
#'
#' y(t) = baseline - delta / (1 + exp(-k * (t - t_half)))
#'
#' @param t Time vector
#' @param baseline Baseline value
#' @param delta Total drop
#' @param k Steepness of decline
#' @param t_half Time of half-maximum drop
sigmoid_decline <- function(t, baseline, delta, k, t_half) {
  baseline - delta / (1 + exp(-k * (t - t_half)))
}
