# Verbatim chunks of notebook 03 (tag pre-migration). Deleted in migration step 11.
# Prepare data: remove NAs and subset
temp_data <- vitals %>%
  filter(!is.na(temperature_C)) %>%
  select(animal_id, outcome, time_hours, temperature_C) %>%
  mutate(
    # Centre time for numerical stability
    t = time_hours / 24,  # convert to days
    y = temperature_C,
    group = as.numeric(outcome)  # 1 = survivor, 2 = non-survivor
  )

# Grouped data object for nlme
temp_grouped <- groupedData(y ~ t | animal_id, data = temp_data)

# Self-starting double-exponential model
# y = baseline + A * exp(-alpha * t) * (1 - exp(-gamma * t))
temp_model <- tryCatch({
  nlme(
    y ~ baseline + A * exp(-alpha * t) * (1 - exp(-gamma * t)),
    data = temp_grouped,
    fixed = list(baseline ~ outcome, A ~ outcome, alpha ~ 1, gamma ~ 1),
    random = baseline + A ~ 1,
    start = c(
      37, 0,     # baseline: intercept + effect of non-survivor
      2, -1,     # A: intercept + effect of non-survivor
      0.5,       # alpha
      2          # gamma
    ),
    control = nlmeControl(maxIter = 200, pnlsTol = 0.01)
  )
}, error = function(e) {
  message("nlme failed: ", e$message)
  message("Falling back to simpler model...")

  # Fallback: fit separately per group using nls
  list(
    survivor = nls(
      temperature_C ~ baseline + A * exp(-alpha * time_hours / 24) *
        (1 - exp(-gamma * time_hours / 24)),
      data = filter(temp_data, outcome == "survivor"),
      start = list(baseline = 37, A = 2, alpha = 0.5, gamma = 2),
      control = nls.control(maxiter = 200)
    ),
    nonsurvivor = nls(
      temperature_C ~ baseline + A * exp(-alpha * time_hours / 24) *
        (1 - exp(-gamma * time_hours / 24)),
      data = filter(temp_data, outcome == "non-survivor"),
      start = list(baseline = 37, A = 2, alpha = 0.3, gamma = 2),
      control = nls.control(maxiter = 200)
    )
  )
})

if (inherits(temp_model, "nlme")) {
  summary(temp_model)
} else {
  cat("=== Survivor model ===\n")
  summary(temp_model$survivor)
  cat("\n=== Non-survivor model ===\n")
  summary(temp_model$nonsurvivor)
}
weight_data <- vitals %>%
  filter(!is.na(weight_pct)) %>%
  select(animal_id, outcome, time_hours, weight_pct) %>%
  mutate(t = time_hours / 24, y = weight_pct)

weight_grouped <- groupedData(y ~ t | animal_id, data = weight_data)

# Model: y = W0 - delta * t / (t + tau) + recovery * max(0, t - t_nadir)
# Simplified: y = W0 - delta * (1 - exp(-k * t)) + R * max(0, t - tr)
weight_model <- tryCatch({
  nlme(
    y ~ W0 - delta * (1 - exp(-k * t)),
    data = weight_grouped,
    fixed = list(W0 ~ 1, delta ~ outcome, k ~ outcome),
    random = W0 + delta ~ 1,
    start = c(
      100,       # W0
      10, 5,     # delta: intercept + non-survivor effect
      0.5, 0.3   # k: intercept + non-survivor effect
    ),
    control = nlmeControl(maxIter = 200, pnlsTol = 0.01)
  )
}, error = function(e) {
  message("Weight nlme failed: ", e$message)
  message("Fitting separate nls models...")
  list(
    survivor = nls(
      weight_pct ~ W0 - delta * (1 - exp(-k * time_hours / 24)),
      data = filter(weight_data, outcome == "survivor"),
      start = list(W0 = 100, delta = 10, k = 0.5)
    ),
    nonsurvivor = nls(
      weight_pct ~ W0 - delta * (1 - exp(-k * time_hours / 24)),
      data = filter(weight_data, outcome == "non-survivor"),
      start = list(W0 = 100, delta = 20, k = 0.5)
    )
  )
})

if (inherits(weight_model, "nlme")) {
  summary(weight_model)
} else {
  cat("=== Survivor ===\n")
  summary(weight_model$survivor)
  cat("\n=== Non-survivor ===\n")
  summary(weight_model$nonsurvivor)
}
glucose_data <- vitals %>%
  filter(!is.na(glucose_mgdl)) %>%
  select(animal_id, outcome, time_hours, glucose_mgdl) %>%
  mutate(t = time_hours / 24, y = glucose_mgdl)

glucose_grouped <- groupedData(y ~ t | animal_id, data = glucose_data)

glucose_model <- tryCatch({
  nlme(
    y ~ G0 - drop * (1 - exp(-k * t)),
    data = glucose_grouped,
    fixed = list(G0 ~ 1, drop ~ outcome, k ~ outcome),
    random = G0 + drop ~ 1,
    start = c(
      160,        # G0
      30, 40,     # drop: intercept + non-survivor effect
      0.3, 0.2    # k: intercept + non-survivor effect
    ),
    control = nlmeControl(maxIter = 200, pnlsTol = 0.01)
  )
}, error = function(e) {
  message("Glucose nlme failed: ", e$message)
  list(
    survivor = nls(
      glucose_mgdl ~ G0 - drop * (1 - exp(-k * time_hours / 24)),
      data = filter(glucose_data, outcome == "survivor"),
      start = list(G0 = 160, drop = 30, k = 0.3)
    ),
    nonsurvivor = nls(
      glucose_mgdl ~ G0 - drop * (1 - exp(-k * time_hours / 24)),
      data = filter(glucose_data, outcome == "non-survivor"),
      start = list(G0 = 160, drop = 80, k = 0.3)
    )
  )
})

if (inherits(glucose_model, "nlme")) {
  summary(glucose_model)
} else {
  cat("=== Survivor ===\n")
  summary(glucose_model$survivor)
  cat("\n=== Non-survivor ===\n")
  summary(glucose_model$nonsurvivor)
}
# Generate predictions from fitted models
t_pred <- seq(0, 168, by = 1)
t_pred_days <- t_pred / 24

# Helper to predict from nls or nlme
predict_curve <- function(model, newdata, outcome_label) {
  if (inherits(model, "list")) {
    # Separate nls models
    key <- ifelse(outcome_label == "survivor", "survivor", "nonsurvivor")
    pred <- predict(model[[key]], newdata = newdata)
  } else {
    # nlme: population-level prediction
    pred <- predict(model, newdata = newdata, level = 0)
  }
  return(pred)
}

# Build prediction data frames
pred_list <- list()
for (out in c("survivor", "non-survivor")) {
  nd <- tibble(
    t = t_pred_days,
    time_hours = t_pred,
    outcome = factor(out, levels = c("survivor", "non-survivor")),
    animal_id = "population"
  )

  pred_list[[out]] <- tibble(
    time_hours = t_pred,
    outcome = out,
    temp_pred    = tryCatch(predict_curve(temp_model, nd, out), error = function(e) rep(NA, length(t_pred))),
    weight_pred  = tryCatch(predict_curve(weight_model, nd, out), error = function(e) rep(NA, length(t_pred))),
    glucose_pred = tryCatch(predict_curve(glucose_model, nd, out), error = function(e) rep(NA, length(t_pred)))
  )
}

predictions <- bind_rows(pred_list) %>%
  mutate(outcome = factor(outcome, levels = c("survivor", "non-survivor")))

# Plot temperature
p_temp <- ggplot() +
  geom_point(data = filter(vitals, !is.na(temperature_C)),
             aes(x = time_hours, y = temperature_C, colour = outcome), alpha = 0.3) +
  geom_line(data = predictions,
            aes(x = time_hours, y = temp_pred, colour = outcome), linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Temperature (C)", title = "Temperature") +
  theme_sepsis()

# Plot weight
p_weight <- ggplot() +
  geom_point(data = filter(vitals, !is.na(weight_pct)),
             aes(x = time_hours, y = weight_pct, colour = outcome), alpha = 0.3) +
  geom_line(data = predictions,
            aes(x = time_hours, y = weight_pred, colour = outcome), linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Weight (% baseline)", title = "Weight") +
  theme_sepsis()

# Plot glucose
p_glucose <- ggplot() +
  geom_point(data = filter(vitals, !is.na(glucose_mgdl)),
             aes(x = time_hours, y = glucose_mgdl, colour = outcome), alpha = 0.3) +
  geom_line(data = predictions,
            aes(x = time_hours, y = glucose_pred, colour = outcome), linewidth = 1.2) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (h)", y = "Glucose (mg/dL)", title = "Glucose") +
  theme_sepsis()

(p_temp / p_weight / p_glucose) +
  plot_annotation(title = "Phenomenological Model Fits",
                  subtitle = "Population-level curves with individual data points")
