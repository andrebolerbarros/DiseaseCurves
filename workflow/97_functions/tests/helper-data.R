# Inputs for step tests: the simulated data passed through step 1, as later notebooks read it.
sim_inputs <- function() {
  suppressPackageStartupMessages(library(tidyverse))
  params <- load_params(file.path(getOption("project.root"), "config", "params"))
  lv <- params$outcome$levels
  x <- simulate_all(params$sim)
  v <- derive_vitals(clean_vitals(x$vitals, params$s1, lv))
  d <- withr::local_tempdir()
  write_prepared(v, vitals_to_long(v, params$vitals$labels), x$terminal,
                 clean_animal_info(x$animal_info, lv), d, params$s1)
  read <- function(k) read_csv(file.path(d, params$s1$outputs[[k]]), show_col_types = FALSE)
  vitals <- read("vitals") %>% mutate(outcome = factor(outcome, levels = lv))
  vitals_long <- read("vitals_long") %>% mutate(outcome = factor(outcome, levels = lv))
  list(params = params, vitals = vitals, vitals_long = vitals_long,
       terminal = read("terminal"), animals = read("animals"))
}

# Evaluates a legacy file in an environment holding `vars`; returns it with every plot shown at top level.
run_legacy <- function(file, vars) {
  env <- list2env(vars, parent = globalenv())
  plots <- list()
  invisible(capture.output(suppressMessages(suppressWarnings(
    for (e in parse(file.path(getOption("project.root"), "workflow/97_functions/tests/legacy", file))) {
      v <- withVisible(eval(e, env))
      if (v$visible && inherits(v$value, "ggplot")) plots <- c(plots, list(v$value))
    }))))
  list(env = env, plots = plots)
}

# Data of every layer of a plot (patchwork: of its last panel and of each earlier one).
layer_values <- function(p) {
  build <- function(g) suppressWarnings(suppressMessages(ggplot_build(g)$data))
  if (inherits(p, "patchwork")) c(lapply(p$patches$plots, layer_values), list(build(p))) else build(p)
}
