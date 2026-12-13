#!/usr/bin/env Rscript
# Writes the simulated development data. Run from the project: Rscript workflow/99_scripts/90_simulate_data.R
# Caution (Q1): it overwrites the Excel files in sim.output.raw_dir.
library(tidyverse)
library(openxlsx)

project_root <- here::here()
source_dir <- file.path(project_root, "workflow", "97_functions", "R")
for (f in list.files(source_dir, "[.]R$", full.names = TRUE)) source(f)
p <- load_params(file.path(project_root, "config", "params"))$sim

x <- write_simulated(simulate_all(p), p, project_root)
msg("Simulated ", nrow(x$animal_info), " animals into ", p$output$raw_dir, " and ", p$output$sim_dir)
