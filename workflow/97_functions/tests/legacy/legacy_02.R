# Verbatim chunks of notebook 02 (tag pre-migration). Deleted in migration step 11.
vitals %>%
  group_by(outcome, time_hours) %>%
  summarise(
    n = sum(!is.na(temperature_C)),
    temp_mean  = round(mean(temperature_C, na.rm = TRUE), 1),
    temp_sd    = round(sd(temperature_C, na.rm = TRUE), 1),
    wt_mean    = round(mean(weight_pct, na.rm = TRUE), 1),
    wt_sd      = round(sd(weight_pct, na.rm = TRUE), 1),
    gluc_mean  = round(mean(glucose_mgdl, na.rm = TRUE), 0),
    gluc_sd    = round(sd(glucose_mgdl, na.rm = TRUE), 0),
    .groups = "drop"
  ) %>%
  kable(caption = "Summary statistics by outcome group and time point")
rates_long <- vitals %>%
  select(animal_id, outcome, time_hours, temp_rate, weight_rate, glucose_rate) %>%
  pivot_longer(
    cols = ends_with("_rate"),
    names_to = "parameter",
    values_to = "rate"
  ) %>%
  mutate(parameter = recode(parameter,
    temp_rate    = "dTemp/dt (C/h)",
    weight_rate  = "dWeight/dt (%/h)",
    glucose_rate = "dGlucose/dt (mg/dL/h)"
  )) %>%
  filter(!is.na(rate))

ggplot(rates_long, aes(x = time_hours, y = rate, colour = outcome)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey50") +
  geom_point(alpha = 0.4) +
  geom_smooth(method = "loess", se = TRUE, alpha = 0.2) +
  facet_wrap(~ parameter, scales = "free_y", ncol = 1) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Time (hours)", y = "Rate of change", colour = "Outcome",
       title = "Rates of Change Over Time") +
  theme_sepsis()
# At each time point, correlate vital parameters
vitals %>%
  filter(!is.na(temperature_C) & !is.na(weight_pct) & !is.na(glucose_mgdl)) %>%
  ggplot(aes(x = temperature_C, y = glucose_mgdl, colour = outcome)) +
  geom_point(alpha = 0.5) +
  geom_smooth(method = "lm", se = FALSE) +
  facet_wrap(~ time_hours, labeller = labeller(time_hours = function(x) paste(x, "h"))) +
  scale_colour_manual(values = outcome_colours) +
  labs(x = "Temperature (C)", y = "Glucose (mg/dL)",
       title = "Temperature-Glucose Relationship Over Time") +
  theme_sepsis()
if (!is.null(terminal) && nrow(terminal) > 0) {
  terminal_mut <- terminal %>%
    mutate(outcome = factor(outcome, levels = c("survivor", "non-survivor")))

  cfu_long <- terminal_mut %>%
    select(animal_id, outcome, starts_with("cfu_")) %>%
    pivot_longer(starts_with("cfu_"), names_to = "organ", values_to = "log10_cfu") %>%
    mutate(organ = str_replace(organ, "cfu_", "") %>% str_replace("_log10", ""))

  p_cfu <- ggplot(cfu_long, aes(x = organ, y = log10_cfu, fill = outcome)) +
    geom_boxplot(alpha = 0.7, outlier.alpha = 0.5) +
    scale_fill_manual(values = outcome_fills) +
    labs(x = "Organ", y = "Log10 CFU/g", fill = "Outcome",
         title = "Pathogen Load at Sacrifice") +
    theme_sepsis()

  immune_long <- terminal_mut %>%
    select(animal_id, outcome, ends_with("_pct")) %>%
    pivot_longer(ends_with("_pct"), names_to = "cell_type", values_to = "percent") %>%
    mutate(cell_type = str_replace(cell_type, "_pct", ""))

  p_immune <- ggplot(immune_long, aes(x = cell_type, y = percent, fill = outcome)) +
    geom_boxplot(alpha = 0.7, outlier.alpha = 0.5) +
    scale_fill_manual(values = outcome_fills) +
    labs(x = "Cell Type", y = "% of Live Cells", fill = "Outcome",
         title = "Immune Cell Composition at Sacrifice") +
    theme_sepsis()

  p_cfu / p_immune
}
