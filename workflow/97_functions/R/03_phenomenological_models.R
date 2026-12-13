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

# Model of each vital (D3). `nlme` is the mixed model (t in days, y the vital); `nls` the per-group fallback.
vital_model_spec <- function(vital) {
  switch(vital,
    temperature = list(
      column = "temperature_C",
      # Fever curve for both outcomes; non-survivors (nonsurv = 1) add a delayed drop (H, t50, width) (Q12)
      nlme   = y ~ baseline + A * exp(-alpha * t) * (1 - exp(-gamma * t)) - nonsurv * H * plogis((t - t50) / width),
      fixed  = list(baseline ~ outcome, A ~ outcome, alpha ~ 1, gamma ~ 1, H ~ 1, t50 ~ 1, width ~ 1),
      random = baseline + A ~ 1,
      nls    = list(
        survivor = temperature_C ~ baseline + A * exp(-alpha * time_hours / 24) * (1 - exp(-gamma * time_hours / 24)),
        `non-survivor` = temperature_C ~ baseline + A * exp(-alpha * time_hours / 24) * (1 - exp(-gamma * time_hours / 24)) -
          H * plogis((time_hours / 24 - t50) / width)
      )
    ),
    weight = list(
      column = "weight_pct",
      nlme   = y ~ W0 - delta * (1 - exp(-k * t)),
      fixed  = list(W0 ~ 1, delta ~ outcome, k ~ outcome),
      random = W0 + delta ~ 1,
      nls    = weight_pct ~ W0 - delta * (1 - exp(-k * time_hours / 24))
    ),
    glucose = list(
      column = "glucose_mgdl",
      nlme   = y ~ G0 - drop * (1 - exp(-k * t)),
      fixed  = list(G0 ~ 1, drop ~ outcome, k ~ outcome),
      random = G0 + drop ~ 1,
      nls    = glucose_mgdl ~ G0 - drop * (1 - exp(-k * time_hours / 24))
    ),
    stop("Unknown vital: ", vital, call. = FALSE))
}

# Non-missing values of one vital, with time in days (t) and the value as y.
model_data <- function(vitals, column) {
  vitals %>%
    filter(!is.na(.data[[column]])) %>%
    select(animal_id, outcome, time_hours, all_of(column)) %>%
    mutate(t = time_hours / 24, y = .data[[column]], nonsurv = as.numeric(outcome == "non-survivor"))
}

# Mixed model across both outcomes; if it fails, one nls fit per outcome group.
# Returns an nlme object, or a list(survivor = , nonsurvivor = ) of nls fits.
fit_vital_nlme <- function(vitals, vital, p) {
  spec <- vital_model_spec(vital)
  v <- p[[vital]]
  data <- model_data(vitals, spec$column)
  grouped <- groupedData(y ~ t | animal_id, data = data)

  tryCatch({
    # do.call puts the formulas and values into the stored call, which predict() re-evaluates
    do.call("nlme", list(spec$nlme, data = quote(grouped), fixed = spec$fixed, random = spec$random,
                         start = unlist(v$start_nlme),
                         control = do.call(nlmeControl, p$control)))
  }, error = function(e) {
    message(vital, " nlme failed: ", e$message)
    message("Fitting separate nls models...")
    control <- if (is.null(v$nls_maxiter)) nls.control() else nls.control(maxiter = v$nls_maxiter)
    fit_group <- function(group) {
      formula <- if (is.list(spec$nls)) spec$nls[[group]] else spec$nls
      nls(formula, data = filter(data, outcome == group), start = v$start_nls[[group]], control = control)
    }
    list(survivor = fit_group("survivor"), nonsurvivor = fit_group("non-survivor"))
  })
}

predict_curve <- function(model, newdata, outcome_label) {
  if (inherits(model, "list")) {
    # Separate nls models
    key <- ifelse(outcome_label == "survivor", "survivor", "nonsurvivor")
    predict(model[[key]], newdata = newdata)
  } else {
    # nlme: population-level prediction
    predict(model, newdata = newdata, level = 0)
  }
}

# Population curves of the three vitals for each outcome. A failed prediction stops, naming the vital.
build_population_predictions <- function(models, grid_hours, outcome_levels) {
  t_pred <- seq(grid_hours$from, grid_hours$to, by = grid_hours$by)
  safe <- function(vital, nd, out) {
    tryCatch(predict_curve(models[[vital]], nd, out), error = function(e) {
      stop("Prediction failed for ", vital, " (", out, "): ", conditionMessage(e), call. = FALSE)
    })
  }
  pred_list <- lapply(outcome_levels, function(out) {
    nd <- tibble(t = t_pred / 24, time_hours = t_pred, nonsurv = as.numeric(out == "non-survivor"),
                 outcome = factor(out, levels = outcome_levels), animal_id = "population")
    tibble(
      time_hours = t_pred,
      outcome = out,
      temp_pred    = safe("temperature", nd, out),
      weight_pred  = safe("weight", nd, out),
      glucose_pred = safe("glucose", nd, out)
    )
  })
  bind_rows(pred_list) %>% mutate(outcome = factor(outcome, levels = outcome_levels))
}

# Data points of one vital with the population curves.
plot_phenom_fit <- function(vitals, predictions, column, pred_column, ylab, title, colours) {
  ggplot() +
    geom_point(data = filter(vitals, !is.na(.data[[column]])),
               aes(x = time_hours, y = .data[[column]], colour = outcome), alpha = 0.3) +
    geom_line(data = predictions,
              aes(x = time_hours, y = .data[[pred_column]], colour = outcome), linewidth = 1.2) +
    scale_colour_manual(values = colours) +
    labs(x = "Time (h)", y = ylab, title = title) +
    theme_sepsis()
}
